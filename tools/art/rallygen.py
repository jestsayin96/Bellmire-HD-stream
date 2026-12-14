# rallygen - THE RALLY GROUNDS (the muster field where the community boss rally is called, System 23), three tiers, Z-up, front = Blender -Y = glTF +Z.
#   blender -b -noaudio -P tools/art/rallygen.py -- --repo <repo> [--px 768] [--only rally_t1] [--sheets]
# Footprint about 15 m by 16 m, gate on the front (-Y) edge, dais/banners at the far (+Y) end.
# WEAR is the spec: t1 trampled dirt, ONE leaning pole with a rag, a cold fire ring, two stumps, a nailed-up dented shield, a rope on stakes;
#   t2 plank dais, three banners on poles, a canvas pavilion with a table, a live fire pit on a spit, shield racks, horn post, drum, palisade at the back;
#   t3 flagged stone court with kerb walls and a gate arch, stone dais with steps, three tall masts with heraldic banners, iron braziers, a bell frame, a tiled armoury, a trophy wall.
import bpy, bmesh, sys, os, math, random
from mathutils import Vector
import numpy as np
def _args(): return sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
def arg(n, d=None):
    a=_args(); return a[a.index(n)+1] if n in a else d
REPO=arg("--repo", r"C:\hd adventure\bellmire-art"); PX=int(arg("--px","768")); ONLY=arg("--only"); SHEETS="--sheets" in _args()
OUTDIR=os.path.join(REPO,"assets","buildings"); RDIR=os.path.join(REPO,"renders","art","town","rally")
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
# ---------------- rally grounds ----------------
def disc(x,y,z,r,k,d=.05,rot=(math.pi/2,0,0),seg=16): return cone(x,y,z,r,r,d,k,rot=rot,seg=seg)
def shield(x,y,z,r,k,boss="iron"):
    disc(x,y,z,r,k); disc(x,y-.03,z,r*.28,boss,d=.05,seg=10)
def stones_ring(x,y,rr,n,k1,k2,h=.22,sz=.34):
    for i in range(n):
        a=2*math.pi*i/n; box(x+rr*math.cos(a),y+rr*math.sin(a),h/2,sz,sz*.8,h,k1 if i%2 else k2,rot=(0,0,a+.3))
def banner(x,y,h,w,bh,k,emb=None,torn=False):
    post(x,y,h,"wood3" if not torn else "gray",w=.14 if h>3 else .11)
    box(x+w/2+.06,y,h-bh/2-.12,w,.03,bh,k)
    box(x+w/2+.06,y-.01,h-.1,w+.1,.05,.06,"wood2")
    if emb: box(x+w/2+.06,y-.03,h-bh/2-.12,w*.4,.02,bh*.35,emb)
    if torn: box(x+w*.85,y,h-bh-.1,w*.3,.03,bh*.3,k,rot=(0,.4,0))
def rope(x0,y0,x1,y1,z,k="rope"):
    L=math.hypot(x1-x0,y1-y0); box((x0+x1)/2,(y0+y1)/2,z,L,.04,.04,k,rot=(0,0,math.atan2(y1-y0,x1-x0)))
def rally_(t):
    r=random.Random(400+t); wk={1:"gray",2:"wood2",3:"wood3"}[t]
    FX=7.4; Y0=-8.0; Y1=8.0
    # ---- the ground itself
    if t==1:
        box(0,0,.01,14.4,15.6,.03,"soil")
        for i in range(14): box(r.uniform(-6,6),r.uniform(-7,7),.03,r.uniform(.8,2.0),r.uniform(.6,1.4),.03,"soil2",rot=(0,0,r.random()*3))
        for i in range(8): box(r.uniform(-6.5,6.5),r.uniform(-7,7),.04,.35,.25,.08,"stone2",rot=(0,0,r.random()*3))
    if t==2:
        box(0,0,.02,14.8,15.8,.05,"soil2")
        box(0,-4.8,.07,2.2,6.4,.05,"wood2")
        for i in range(7): box(0,-7.4+i*.9,.1,2.2,.05,.02,"dark")
        for i in range(5): box(r.uniform(-6.5,6.5),r.uniform(-6,6),.06,.4,.3,.08,"stone2",rot=(0,0,r.random()*3))
    if t==3:
        box(0,0,.06,14.8,15.6,.12,"stone2")
        for i in range(10):
            for j in range(10):
                if (i+j)%2==0: box(-6.6+i*1.46,-7.0+j*1.55,.121,1.42,1.5,.012,"stone")
    # ---- fire: cold ring, live pit, braziers later
    if t==1:
        stones_ring(0,.5,1.0,8,"stone2","gray"); cone(0,.5,.05,.8,.8,.04,"dark",seg=12)
    if t==2:
        stones_ring(0,-.6,1.15,10,"stone","stone2",h=.3); cone(0,-.6,.12,.9,.9,.06,"dark",seg=12)
        for i in range(5): cone(r.uniform(-.4,.4),-.6+r.uniform(-.4,.4),.3,.14,.02,.4,"red" if i%2 else "gold",seg=5)
        for s_ in(-1,1): post(s_*1.5,-.6,1.2,"wood3",w=.1)
        box(0,-.6,1.18,3.1,.06,.06,"iron"); cone(0,-.6,.95,.12,.12,.9,"wood2",rot=(0,math.pi/2,0),seg=6)
    # ---- the pole / banners
    if t==1:
        post(-3.6,3.0,4.2,"gray",lean=.07,w=.12); box(-3.05,3.0,3.55,1.05,.03,.85,"cloth",rot=(0,.05,0)); box(-3.2,2.99,3.4,.4,.03,.35,"patch")
        box(-2.7,3.0,3.1,.4,.03,.45,"cloth",rot=(0,.5,0))
    if t==2:
        for x,k_ in((-2.2,"red"),(0,"blue"),(2.2,"cream")): banner(x-.6,6.3,5.0,1.2,1.9,k_,"gold" if k_!="cream" else "red")
    if t==3:
        for x,k_,e in((-3.4,"red","gold"),(0,"blue","cream"),(3.4,"red","gold")):
            banner(x-.7,6.4,8.0,1.45,3.0,k_,e); ball(x-.7,6.4,8.12,.22,"gold")
    # ---- stumps / seating
    if t==1:
        for (x,y,h) in((-1.9,-.9,.45),(2.1,-.2,.38)): cone(x,y,h/2,.3,.34,h,"wood2",seg=8)
        box(.2,-3.0,.3,2.4,.4,.07,"gray",rot=(0,0,.05))
        for s_ in(-1,1): post(.2+s_*.9,-3.0,.3,"gray",w=.08)
    if t==2:
        for s_ in(-1,1):
            box(s_*3.6,-2.6,.3,2.8,.42,.08,"wood3")
            for q in(-1,1): post(s_*3.6+q*1.1,-2.6,.3,"wood3",w=.09)
    # ---- dais / stage
    if t==2:
        box(0,4.0,.22,6.0,2.6,.44,"wood3"); box(0,2.5,.1,3.2,.8,.2,"wood3")
        for i in range(10): box(-2.7+i*.6,2.74,.46,.55,.05,.02,"wood2")
        box(0,4.5,.8,1.0,.7,.7,"wood2"); box(0,4.5,1.18,1.3,.9,.06,"wood3")
    if t==3:
        box(0,4.4,.3,8.0,3.8,.6,"stone"); box(0,4.4,.72,6.4,3.0,.24,"stone2"); box(0,4.4,.86,6.4,3.0,.04,"stone")
        for i in range(4): box(0,2.0-i*.0,.08+i*0.0,5.2-i*.0,.0,.0,"stone") if False else None
        for i,w_ in enumerate((5.0,4.4,3.8)): box(0,2.15-.0,.12+i*.2,w_,.9,.24,"stone2" if i%2 else "stone")
        box(0,4.8,1.2,1.2,.8,.6,"stone"); box(0,4.8,1.55,1.5,1.0,.1,"stone2")
        cone(-1.4,3.5,1.3,.32,.28,.9,"wood3",seg=10)    # a war-drum on the dais
    # ---- the pavilion (t2)
    if t==2:
        cx,cy,sx,sy,wh=-4.4,3.8,3.8,3.2,2.3
        for a_ in(-1,1):
            for b_ in(-1,1): post(cx+a_*sx/2,cy+b_*sy/2,wh,"wood2",w=.14)
        roof(cx,cy,sx,sy,wh,22,"cream","red",over=.35,th=.08)
        box(cx,cy,.85,2.4,.9,.08,"wood3")
        for a_ in(-1,1):
            for b_ in(-1,1): post(cx+a_*1.0,cy+b_*.38,.8,"wood3",w=.07)
        box(cx,cy+.2,.97,.5,.35,.04,"cream"); ball(cx-.6,cy-.2,1.05,.1,"gold")
        box(cx,cy+sy/2+.02,1.2,sx,.04,2.1,"cloth")     # back cloth
    # ---- armoury, bell and trophy (t3)
    if t==3:
        # armoury lean-to on the east side
        for q in range(3): box(7.3,2.6,.45+q*.9,.5,4.8,.9,"stone" if q%2 else "stone2")
        box(7.3,2.6,2.85,.5,4.8,.2,"stone")
        for yy in(0.1,5.1):
            for xx in(5.4,7.3): box(xx,yy,1.5,.3,.3,3.0,"wood3")
        box(6.35,2.6,3.15,2.9,5.5,.14,"tile",rot=(0,-.26,0)); box(5.4,2.6,2.98,.3,5.4,.2,"wood3")
        for i in range(5): box(5.9+i*.0,0.8+i*.8,1.45+.0,.05,.05,2.0,"wood3",rot=(.12,0,0)); box(5.9,0.8+i*.8,2.5,.1,.04,.28,"iron")
        for i,k_ in enumerate(("red","blue","cream","red")): shield(7.0,1.0+i*1.15,1.9,.38,k_,"gold")
        # bell frame on the west side
        for yy in(-1.1,1.1): post(-6.3,-.5+yy,3.6,"wood3",w=.24)
        box(-6.3,-.5,3.7,.3,2.6,.3,"wood3")
        cone(-6.3,-.5,2.9,.55,.2,.95,"gold",seg=14); ball(-6.3,-.5,2.35,.1,"iron")
        box(-6.3,-.5,.12,1.6,3.0,.2,"stone")
        # trophy wall, back-left
        for xx in(-6.6,-3.6): post(xx,7.4,3.2,"wood3",w=.24)
        box(-5.1,7.4,3.0,3.4,.24,.26,"wood3")
        ball(-5.1,7.3,2.3,.45,"cream",(1,.9,1.1)); cone(-5.5,7.3,2.65,.14,.04,.9,"cream",rot=(0,.8,0),seg=6); cone(-4.7,7.3,2.65,.14,.04,.9,"cream",rot=(0,-.8,0),seg=6)
        for xx in(-6.1,-4.1): shield(xx,7.3,1.5,.4,"cream","gold")
        # braziers
        for (x,y) in((-4.6,-3.8),(4.6,-3.8),(-4.6,1.2),(4.6,1.2)):
            for c in range(3): box(x,y,.28+c*.4,.6-.04*c,.6-.04*c,.4,"stone" if c%2 else "stone2")
            cone(x,y,1.55,.42,.3,.28,"iron",seg=12); cone(x,y,1.85,.2,.02,.5,"gold",seg=7)
    # ---- shield racks, horn, drum, barrel
    if t==1:
        post(3.9,3.2,1.7,"gray",w=.11); shield(3.9,3.12,1.35,.34,"patch","gray"); box(3.9,3.1,1.35,.06,.02,.5,"dark",rot=(0,.6,0))
        cone(5.3,-2.0,.4,.3,.27,.8,"gray",seg=8); box(5.3,-2.0,.82,.5,.1,.05,"gray",rot=(0,0,.6))
    if t==2:
        for s_ in(1,):
            for xx in(4.6,): 
                for q in(-1,1): post(xx+q*1.1,3.4,1.9,"wood2",w=.12)
                box(xx,3.4,1.75,2.5,.12,.1,"wood2"); box(xx,3.4,.9,2.5,.1,.08,"wood2")
                for i,k_ in enumerate(("red","blue","cream")): shield(xx-.8+i*.8,3.3,1.3,.36,k_,"iron")
        post(4.1,-1.6,2.1,"wood3",w=.11); cone(4.5,-1.6,2.1,.1,.22,.8,"cream",rot=(0,math.pi/2,0),seg=8)
        cone(2.6,-3.2,.38,.34,.3,.76,"wood2",seg=10); disc(2.6,-3.2,.78,.35,"cream",d=.03,rot=(0,0,0),seg=12)
    # ---- boundary
    if t==1:
        for (x,y) in((-6.4,-6.4),(-3.0,-7.0),(1.6,-6.6),(5.0,-7.2),(6.8,-3.0),(6.9,2.0)): post(x,y,1.0,"gray",lean=.18,w=.1)
        rope(-6.4,-6.4,-3.0,-7.0,.75,"cloth"); rope(-3.0,-7.0,1.6,-6.6,.55,"cloth"); rope(5.0,-7.2,6.8,-3.0,.6,"cloth")
    if t==2:
        for a in((-FX,Y0,-1.5,Y0),(1.5,Y0,FX,Y0),(-FX,Y0,-FX,-1.0),(FX,Y0,FX,-1.0)): fence(*a,"wood2","wood3",seed=31)
        for s_ in(-1,1): post(s_*1.5,Y0,2.3,"wood3",w=.2)
        box(0,Y0,2.45,3.6,.2,.2,"wood3")
        for i in range(30):                             # the sharpened palisade at the back and sides
            x=-FX+i*(2*FX/29); box(x,Y1,1.2,.3,.3,2.4,"wood2" if i%3 else "wood3"); cone(x,Y1,2.55,.15,.01,.3,"wood2",seg=5)
        for s_ in(-1,1):
            for i in range(8):
                y=Y1-.5-i*.62; box(s_*FX,y,1.0,.3,.3,2.0,"wood2"); cone(s_*FX,y,2.15,.15,.01,.3,"wood2",seg=5)
    if t==3:
        def wall(x0,y0,x1,y1,gaps=()):
            Lw=math.hypot(x1-x0,y1-y0); n=int(Lw/.9); ang=math.atan2(y1-y0,x1-x0)
            for i in range(n):
                a_=(i+.5)*Lw/n
                if any(ga<=a_<=gb for ga,gb in gaps): continue
                xm=x0+(x1-x0)*(i+.5)/n; ym=y0+(y1-y0)*(i+.5)/n
                for c in range(3): box(xm,ym,.22+c*.3,Lw/n*(1.02-.03*c),.55-.04*c,.29,"stone" if (i+c)%2 else "stone2",rot=(0,0,ang))
                box(xm,ym,1.05,Lw/n*1.04,.66,.12,"stone")
        wall(-FX,Y0,-1.9,Y0); wall(1.9,Y0,FX,Y0); wall(-FX,Y0,-FX,Y1); wall(FX,Y0,FX,Y1); wall(-FX,Y1,FX,Y1)
        for s_ in(-1,1):
            for c in range(7): box(s_*1.9,Y0,.2+c*.42,.7,.7,.42,"stone" if c%2 else "stone2")
            ball(s_*1.9,Y0,3.3,.22,"gold")
        for c in range(6): box(0,Y0,2.6+.0,4.6-c*.0,.7,.0,"stone") if False else None
        box(0,Y0,3.05,4.6,.8,.5,"stone"); box(0,Y0,3.45,4.2,.7,.3,"stone2")
        for s_ in(-1,1): box(s_*1.2,Y0-.38,3.05,.5,.05,.3,"gold")
BUILDERS={f"rally_t{t}":(lambda t=t: rally_(t)) for t in(1,2,3)}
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
        h=hero(0.0,-10.8); cam((cx,cy-1,cz),d*.95,12,22); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.03)
        res[key]=dims
    if not ONLY:
        clear_scene(); light(); gap=16
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"rally_t{t}"]()
            for o in bpy.data.objects:
                if o not in before and o.parent is None: o.location.x+=(i-1)*gap
        bpy.context.view_layer.update(); mn,mx=bounds(); zc=(mn[2]+mx[2])/2
        ground(0,0,(mx[0]-mn[0])*0.55,(mx[1]-mn[1])*0.75,"grass")
        cam((0,0,zc),(mx[0]-mn[0])*1.7+8,0,30); render_to(os.path.join(RDIR,"rally_tiers_side_by_side.png"),0.03)
        cam((0,0,zc),(mx[0]-mn[0])*1.8+8,0,55); render_to(os.path.join(RDIR,"rally_tiers_top.png"),0.03)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
