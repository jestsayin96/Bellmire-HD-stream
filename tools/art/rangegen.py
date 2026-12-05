# rangegen - THE ARCHERY RANGE (data/town/bellmire.json site_003, landmark "range"), three tiers, Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/rangegen.py -- --repo <repo> [--px 768] [--only range_t1] [--sheets]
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
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","range")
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
# ---------------- range ----------------
def target(x,y,t,z=None):
    # faces -Y (the shooters). stand legs, straw disc, painted rings stepped toward -Y.
    R={1:.45,2:.62,3:.75}[t]; zc=z if z else {1:.6,2:1.25,3:1.35}[t]; dy=-1
    legk={1:"gray",2:"wood2",3:"wood3"}[t]
    if t==1:
        box(x,y,.55,1.15,.55,1.0,"straw")
        post(x-.45,y+.1,1.25,legk,lean=.10,w=.1); post(x+.45,y+.1,1.1,legk,lean=-.12,w=.1)
        cone(x,y-.29,.65,.30,.30,.02,"cream",rot=(math.pi/2,0,0),seg=14); cone(x,y-.30,.65,.12,.12,.02,"patch",rot=(math.pi/2,0,0),seg=10)
        return
    for s_ in(-1,1): post(x+s_*(R*.8),y+.15,zc+.5,legk,w=.12)
    box(x,y+.15,.55,R*1.8,.1,.1,legk); box(x,y+.15,zc-R-.1,R*1.9,.12,.12,legk)
    for s_ in(-1,1): box(x+s_*R*.55,y+.28,.7,.07,.07,1.3,legk,rot=(.5,0,0))
    cone(x,y,zc,R,R,.28,"straw",rot=(math.pi/2,0,0),seg=18)
    if t==3: cone(x,y+.02,zc,R*1.07,R*1.07,.22,"wood3",rot=(math.pi/2,0,0),seg=18); cone(x,y-.03,zc,R*1.03,R*1.03,.26,"straw",rot=(math.pi/2,0,0),seg=18)
    rings=[("cream",.9),("red",.68),("cream",.46),("red",.24)] if t==2 else [("cream",.9),("red",.74),("blue",.56),("red",.38),("gold",.18)]
    for n,(k_,f) in enumerate(rings): cone(x,y-.15-.012*n,zc,R*f,R*f,.016,k_,rot=(math.pi/2,0,0),seg=18)
    for (dx,dz) in((.12,.1),(-.3,-.2),(.4,.25),(-.05,-.38))[: (2 if t==2 else 4)]:
        box(x+dx*R,y-.45,zc+dz*R,.018,.6,.018,"wood2"); box(x+dx*R,y-.8,zc+dz*R,.05,.14,.05,"red")
def bow(x,y,z,lean,k="wood3"):
    box(x,y,z,.05,.05,1.5,k,rot=(0,lean,0)); box(x+.07*math.sin(lean)*-1,y-.03,z,.012,.012,1.4,"cream",rot=(0,lean,0))
def range_(t):
    r=random.Random(300+t); wk={1:"gray",2:"wood2",3:"wood3"}[t]
    FX=6.2; Y0=-10; Y1=10
    # ground lane marks / the shooting line
    if t==1:
        box(0,-4.5,.02,5.5,.07,.03,"dark",rot=(0,0,.03)); post(-2.9,-4.5,.35,"gray",w=.07); post(2.9,-4.4,.28,"gray",w=.07)
        for i in range(5): box(r.uniform(-2.5,2.5),r.uniform(0,6),.03,.45,.25,.08,"stone2",rot=(0,0,r.random()))
    if t==2:
        box(0,-4.5,.04,6.0,.28,.08,"wood2"); box(0,-4.5,.09,6.0,.06,.02,"cream")
        for s_ in(-1,1):
            for yy in(-4.5,1.5,7.0): post(s_*3.1,yy,.9,"wood2",w=.1)
            box(s_*3.1,1.0,.75,.04,12,.05,"rope"); box(s_*3.1,1.0,.45,.04,12,.05,"rope")
    if t==3:
        box(0,-4.5,.07,6.4,.4,.14,"stone"); box(0,-4.5,.15,6.4,.07,.02,"cream")
        for yy in(0.5,4.0):
            box(0,yy,.05,.9,.45,.1,"stone2"); box(0,yy,.11,.5,.12,.02,"cream")
        for s_ in(-1,1):
            for yy in(-4.5,.5,5.5):
                box(s_*3.3,yy,.3,.4,.4,.6,"stone"); box(s_*3.3,yy,.65,.5,.5,.1,"stone2")
            box(s_*3.3,1.0,.55,.05,10.4,.05,"iron")
    # backstop
    BY=8.9
    if t==1:
        for i in range(7):
            hb=.6+.2*r.random(); box(-4.6+i*1.5,BY+r.uniform(-.1,.1),hb/2,1.5,1.2,hb,"soil" if i%2 else "soil2")
        target(0.4,BY-.9,1)
    if t==2:
        box(0,BY,.6,11.6,1.8,1.2,"soil2"); box(0,BY-.95,.7,11.6,.1,1.3,"wood2")
        for i in range(24): box(-5.5+i*.48,BY-1.02,.7,.46,.03,1.32,"wood3")
        box(0,BY-1.0,1.4,11.8,.18,.1,"wood2")
        for x in(-3.6,0,3.6): target(x,BY-1.6,2)
    if t==3:
        box(0,BY,1.2,12.0,1.4,2.4,"stone2")
        for c in range(9):
            for i in range(10): box(-5.4+i*1.2+(.6 if c%2 else 0),BY-.72,.14+c*.27,1.18,.06,.26,"stone" if (i+c)%2 else "stone2")
        box(0,BY,2.5,12.4,1.7,.18,"stone")
        for s_ in(-1,1):
            for q in range(2): box(s_*(5.6-q*5.6),BY-.9,1.25,.6,.5,2.5,"stone")
        for x in(-4.4,-2.2,0,2.2,4.4): target(x,BY-1.9,3)
    # boundary
    if t==1:
        fence(-FX,Y0,-FX,Y1,"gray","gray",gaps=((6,9),),lean=.14,seed=21,rails=1,h=1.0); fence(FX,Y0,FX,Y1,"gray","gray",gaps=((11,14),),lean=.14,seed=22,rails=1,h=1.0)
        fence(-FX,Y0,-1.2,Y0,"gray","gray",lean=.14,seed=23,rails=1,h=1.0); fence(1.6,Y0,FX,Y0,"gray","gray",gaps=((1.0,2.6),),lean=.14,seed=24,rails=1,h=1.0)
    if t==2:
        for a in((-FX,Y0,-FX,Y1),(FX,Y0,FX,Y1),(-FX,Y0,-1.4,Y0),(1.4,Y0,FX,Y0)): fence(*a,"wood2","wood3",seed=25)
        for s_ in(-1,1): post(s_*1.4,Y0,1.7,"wood3",w=.2); box(s_*.7,Y0-.02,1.0,1.4,.06,.9,"wood3"); box(s_*.7,Y0-.03,.78,1.4,.05,.06,"wood2",rot=(0,0,-s_*.5))
    if t==3:
        def wall(x0,y0,x1,y1,gaps=()):
            Lw=math.hypot(x1-x0,y1-y0); n=int(Lw/.9); ang=math.atan2(y1-y0,x1-x0)
            for i in range(n):
                a_=(i+.5)*Lw/n
                if any(ga<=a_<=gb for ga,gb in gaps): continue
                xm=x0+(x1-x0)*(i+.5)/n; ym=y0+(y1-y0)*(i+.5)/n
                for c in range(3): box(xm,ym,.22+c*.3,Lw/n*(1.02-.03*c),.5-.04*c,.29,"stone" if (i+c)%2 else "stone2",rot=(0,0,ang))
                box(xm,ym,1.0,Lw/n*1.04,.62,.12,"stone")
        wall(-FX,Y0,-1.7,Y0); wall(1.7,Y0,FX,Y0); wall(-FX,Y0,-FX,Y1); wall(FX,Y0,FX,Y1)
        for s_ in(-1,1):
            for c in range(5): box(s_*1.5,Y0,.2+c*.38,.55,.55,.38,"stone" if c%2 else "stone2")
            box(s_*1.5,Y0,2.15,.7,.7,.14,"stone"); ball(s_*1.5,Y0,2.35,.16,"stone")
            for k_ in range(6): box(s_*.75-.6+k_*.24,Y0-.03,1.0,.04,.04,1.45,"iron")
    # shooting shelter / the things the archers keep
    if t==1:
        post(-4.2,-7.6,1.5,"gray",w=.14); bow(-4.05,-7.7,.78,.18,"gray"); box(-3.5,-7.7,.2,.5,.35,.4,"sack")
        box(-3.2,-7.6,.06,.05,.9,.04,"wood2",rot=(0,0,.3))   # a stray arrow in the dirt
    if t==2:
        sx,sy,cx,cy=4.2,3.2,-3.0,-8.0
        for a in(-1,1):
            for b in(0,1): post(cx+a*sx/2,cy+(b-.5)*sy,2.5 if b==0 else 2.1,"wood2",w=.16)
        box(cx,cy,2.55,sx+.5,sy+.6,.1,"shingle",rot=(.13,0,0)); box(cx,cy+sy/2,.5,sx,.08,.9,"wood2")
        box(cx,cy+.5,.5,3.2,.5,.08,"wood3"); box(cx,cy+.5,.25,.12,.4,.5,"wood3")
        for n in range(3): bow(cx-1.0+n*.55,cy+sy/2-.1,.95,.1*(n-1),"wood3")
        cone(cx+1.7,cy+.8,.4,.22,.2,.8,"wood2",seg=10); cone(cx+1.7,cy+.8,.82,.2,.2,.02,"iron",seg=10)
        for n in range(4): box(cx+1.7+(n-1.5)*.04,cy+.8,1.0,.015,.015,.5,"cream")
    if t==3:
        cx,cy,sx,sy,wh=-3.0,-7.6,6.2,4.2,3.1
        box(cx,cy,.1,sx+.5,sy+.5,.2,"stone")
        for a in(-1,1):
            for b in(-1,1):
                for c in range(6): box(cx+a*sx/2,cy+b*sy/2,.28+c*.5,.55,.55,.5,"stone" if c%2 else "stone2")
        for a in(-1,1): box(cx+a*sx/2,cy,wh+.1,.5,sy+.5,.22,"wood3")
        for b in(-1,1): box(cx,cy+b*sy/2,wh+.1,sx+.5,.5,.22,"wood3")
        gable(cx,cy-sy/2-.2,sx+.5,1.6,.14,wh+.2,"white"); gable(cx,cy+sy/2+.2,sx+.5,1.6,.14,wh+.2,"white")
        hh=roof(cx,cy,sx,sy,wh+.2,30,"tile",over=.5); box(cx,cy,wh+.2+hh+.14,.25,sy+1.4,.14,"tile")
        box(cx,cy+sy/2-.15,1.0,sx-.7,.3,.9,"stone2")
        for n in range(5): bow(cx-2.0+n*.9,cy+sy/2-.6,1.25,.08*(n-2),"wood3")
        box(cx-2.0,cy+sy/2-.55,.5,.2,.2,.3,"cream") if False else None
        box(cx+.4,cy-.3,.45,3.4,.5,.1,"wood3"); box(cx+.4,cy-.3,.22,.14,.4,.44,"wood3")
        cone(cx+2.6,cy+1.5,.45,.25,.22,.9,"wood3",seg=10); cone(cx+2.6,cy+1.5,.92,.23,.23,.02,"iron",seg=10)
        # banner pole and score board
        post(-FX+.7,-7.0,5.0,"wood3",w=.14); box(-FX+1.5,-7.0,4.5,1.5,.04,.9,"red"); box(-FX+1.5,-7.02,4.5,.55,.03,.55,"gold")
        post(FX-1.2,-3.0,1.9,"wood3",w=.14); box(FX-1.2,-3.08,1.65,1.2,.06,.8,"cream")
        for i in range(4): box(FX-1.2,-3.12,1.45+.0,.0,.0,.0,"dark") if False else box(FX-1.65+i*.3,-3.12,1.65,.12,.02,.4,"dark")
        ball(FX-.8,-3.14,1.45,.05,"seal")
BUILDERS={f"range_t{t}":(lambda t=t: range_(t)) for t in(1,2,3)}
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
        if not (mn[2]>-0.02 and mn[2]<0.12):
            lo=sorted(((min((o.matrix_world@Vector(c))[2] for c in o.bound_box),o.name,tuple(round(v,2) for v in o.location)) for o in meshes()))[:4]; print("LOWEST",lo)
        assert mn[2]>-0.02 and mn[2]<0.12, f"{key} not on ground z={mn[2]}"
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} min={[round(v,2) for v in mn]} max={[round(v,2) for v in mx]} objs={len(meshes())}")
        export("town_"+key)
        ground(cx,cy,dims[0]*0.62,dims[1]*0.62,"grass")
        d=max(dims)*3.0+2
        for v,az in(("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,24); render_to(os.path.join(RDIR,f"{key}_{v}.png"),0.03)
        bpy.data.objects.remove(bpy.data.objects["Ground"],do_unlink=True); ground(cx,cy-1,dims[0]*0.62,dims[1]*0.7,"grass")
        h=hero(0.0,-12.6); cam((cx,cy-1,cz),d*.95,12,22); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.03)
        res[key]=dims
    if not ONLY:
        clear_scene(); light(); gap=16
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"range_t{t}"]()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.55,(mx[1]-mn[1])*0.75,"grass")
        cam((0,0,zc),(mx[0]-mn[0])*1.7+8,0,30); render_to(os.path.join(RDIR,"range_tiers_side_by_side.png"),0.03)
        cam((0,0,zc),(mx[0]-mn[0])*1.8+8,0,55); render_to(os.path.join(RDIR,"range_tiers_top.png"),0.03)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
