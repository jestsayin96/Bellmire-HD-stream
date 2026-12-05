# lanterngen - THE STREET LANTERN POST (growth.gd _street_lanterns, town level 3+; lore_lines town_street_lanterns), three tiers keyed 1/5/9, Z-up, front = Blender -Y = glTF +Z (the lamp hangs out over the street on the front).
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
OUTDIR=os.path.join(REPO,"assets","props","street"); RDIR=os.path.join(REPO,"renders","art","town","lantern")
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

# ---------------- street lantern ----------------
PAL.update({"glow":(1.0,.80,.40),"tin":(.30,.29,.28)})
_M0=M
def M(k):
    m=_M0(k)
    if k=="glow":
        b=m.node_tree.nodes.get("Principled BSDF")
        b.inputs["Emission Color"].default_value=(1.0,.78,.35,1); b.inputs["Emission Strength"].default_value=3.0
    return m
def arm(R,zb,th,k,n=6,x=0.0,sgn=-1):
    # quarter arc in the YZ plane: leaves the post going up, ends horizontal R out toward sgn*Y at height zb+R
    for i in range(n):
        a0=math.radians(90*i/n); a1=math.radians(90*(i+1)/n)
        p0=(sgn*(R-R*math.cos(a0)),zb+R*math.sin(a0)); p1=(sgn*(R-R*math.cos(a1)),zb+R*math.sin(a1))
        dy=p1[0]-p0[0]; dz=p1[1]-p0[1]; L=math.hypot(dy,dz)
        box(x,(p0[0]+p1[0])/2,(p0[1]+p1[1])/2,th,L*1.08,th,k,rot=(math.atan2(dz,dy),0,0))
    return (sgn*R,zb+R)
def chain(y,ztop,zbot,k="iron",w=.025):
    n=max(2,int((ztop-zbot)/.07))
    for i in range(n): box(0,y,ztop-(i+.5)*(ztop-zbot)/n,w*(1.6 if i%2 else 1),w*(1 if i%2 else 1.6),(ztop-zbot)/n*.8,k)
def tin_lamp(y,z):
    box(0,y,z,.26,.26,.32,"iron"); box(0,y-.135,z,.17,.02,.22,"glow"); box(0,y+.135,z,.17,.02,.22,"dark")
    box(-.135,y,z,.02,.17,.22,"glow"); box(.135,y,z,.02,.17,.22,"glow")
    cone(0,y,z+.2,.2,.03,.1,"gray",rot=(0,0,math.pi/4),seg=4); box(0,y,z+.27,.14,.02,.02,"iron")
def frame_lamp(y,z,s=.36):
    h=s*1.15; box(0,y,z-h/2-.02,s*1.15,s*1.15,.05,"iron")
    box(0,y,z,s*.8,s*.8,h*.9,"glow")
    for sx in(-1,1):
        for sy in(-1,1): box(sx*s/2,y+sy*s/2,z,.035,.035,h,"iron")
    cone(0,y,z+h/2+.1,s*.9,.03,.22,"iron",rot=(0,0,math.pi/4),seg=4); ball(0,y,z+h/2+.24,.04,"iron")
def hex_lamp(y,z,r=.2,h=.46,x=0.0):
    cone(x,y,z-h/2-.04,r*.9,r*1.15,.07,"iron",seg=6); cone(x,y,z,r,r,h,"glow",seg=6)
    for i in range(6):
        a=math.radians(60*i+30); box(x+r*1.02*math.cos(a),y+r*1.02*math.sin(a),z,.03,.03,h*1.02,"iron")
    cone(x,y,z+h/2+.13,r*1.6,.05,.26,"iron",seg=6); ball(x,y,z+h/2+.3,.05,"gold")
def street_lantern(t):
    r=random.Random(500+t)
    if t==1:
        post(0,0,2.5,"gray",lean=.05,w=.16)
        for i in range(6): a=i*1.05+r.random()*.3; ball(.3*math.cos(a),.3*math.sin(a),.07,.1+.04*r.random(),"stone2",(1,1,.7))
        box(0,0,2.2,.2,.2,.05,"rope"); box(.1,-.09,1.6,.2,.02,.28,"patch",rot=(0,.08,0))
        tip=arm(.42,2.0,.07,"wood2",n=3)
        box(0,-.12,1.95,.05,.05,.6,"gray",rot=(-.0,0,0)); box(0,tip[0],tip[1]-.06,.02,.02,.25,"rope")
        tin_lamp(tip[0],tip[1]-.30)
        cone(.4,-.35,.1,.07,.07,.2,"tin"); box(-.35,-.3,.03,.03,.03,.14,"cream",rot=(0,1.2,0))
    elif t==2:
        box(0,0,.12,.55,.55,.24,"stone"); box(0,0,1.7,.18,.18,2.92,"wood2"); box(0,0,3.18,.25,.25,.07,"wood3")
        for z in(.55,1.5,2.3): box(0,0,z,.215,.215,.05,"iron")
        box(.14,0,1.9,.05,.05,.2,"iron"); box(.14,.07,2.0,.05,.14,.05,"iron")
        tip=arm(.7,2.15,.05,"iron",n=6); box(0,-.2,2.05,.04,.04,.56,"iron",rot=(0,0,0))
        chain(tip[0],tip[1],tip[1]-.34); frame_lamp(tip[0],tip[1]-.34-.24,.34)
        box(0,-.34,.3,.14,.02,.18,"cream")
    else:
        box(0,0,.18,.82,.82,.36,"stone"); box(0,0,.5,.6,.6,.28,"stone2"); box(0,-.31,.5,.3,.02,.17,"gold")
        cone(0,0,2.1,.095,.058,2.9,"iron",seg=12)
        for z in(.95,1.75,2.55): cone(0,0,z,.125,.125,.09,"iron",seg=12)
        box(0,0,2.25,.8,.045,.045,"iron"); ball(.4,0,2.25,.04,"iron"); ball(-.4,0,2.25,.04,"iron")
        cone(0,0,3.58,.13,.04,.14,"gold",seg=8); ball(0,0,3.68,.06,"gold")
        tip=arm(.95,2.5,.06,"iron",n=8); ball(0,-.05,3.1,.05,"gold")
        chain(tip[0],tip[1],tip[1]-.26); hex_lamp(tip[0],tip[1]-.26-.27)
        t2_=arm(.45,2.75,.04,"iron",n=4,sgn=1); chain(t2_[0],t2_[1],t2_[1]-.15); hex_lamp(t2_[0],t2_[1]-.15-.16,r=.12,h=.28)
BUILDERS={f"street_lantern_t{t}":(lambda t=t: street_lantern(t)) for t in(1,2,3)}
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

def disc(cx,cy,r):
    o=cone(cx,cy,-.02,r,r,.04,"grass",seg=40); o.name="Ground"
def main():
    setup(PX); res={}
    for key in ([ONLY] if ONLY else ORDER):
        clear_scene(); light(); BUILDERS[key](); bpy.context.view_layer.update()
        mn,mx=bounds()
        if mn[2]<0:
            for o in meshes(): o.location.z-=mn[2]
            bpy.context.view_layer.update(); mn,mx=bounds()
        dims=[mx[i]-mn[i] for i in range(3)]
        assert mn[2]>-0.02 and mn[2]<0.12, f"{key} not on ground z={mn[2]}"
        cx=(mn[0]+mx[0])/2; cy=(mn[1]+mx[1])/2; cz=(mn[2]+mx[2])/2
        print(f"{key} x={dims[0]:.2f} y={dims[1]:.2f} z={dims[2]:.2f} objs={len(meshes())}")
        export(key)
        disc(cx,cy,1.5); d=dims[2]*2.7
        for v,az in(("front",0),("side",90),("back",180)):
            cam((cx,cy,cz),d,az,12); render_to(os.path.join(RDIR,f"{key}_{v}.png"),0.02)
        h=hero(1.15,-.1); cam((.55,cy,1.5),dims[2]*2.9,22,12); render_to(os.path.join(RDIR,f"{key}_hero.png"),0.03)
        res[key]=dims
    if not ONLY:
        clear_scene(); light(); gap=3.4; H=[]
        for i,t in enumerate((1,2,3)):
            before=set(bpy.data.objects); BUILDERS[f"street_lantern_t{t}"]()
            newo=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
            lo=min((o.matrix_world@Vector(c))[2] for o in newo for c in o.bound_box)
            for o in newo: o.location.x+=(i-1)*gap; o.location.z-=min(lo,0)
        bpy.context.view_layer.update()
        for i in range(3): H.append(res[ORDER[i]][2])
        assert H[0]<H[1]<H[2], f"tier heights do not grow {H}"
        [disc((i_-1)*gap,0,1.25) for i_ in range(3)]; s=bpy.context.scene; s.render.resolution_x=1536; s.render.resolution_y=768
        d=18.0; cam((0,-.2,2.2),d,28,10)
        frac=[h_/(2*d*(18/50)*(768/1536)) for h_ in H]; print("SHEET tier height / sheet height",[round(f,3) for f in frac])
        assert min(frac)>=0.16, f"ladder sheet subjects too small {frac}"
        render_to(os.path.join(RDIR,"street_lantern_tiers_side_by_side.png"),0.02)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
