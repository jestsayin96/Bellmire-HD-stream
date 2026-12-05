# lanterngen - THE STREET LANTERN POST (growth.gd _street_banners, town level 3+; lore_lines town_street_banners), three tiers keyed 1/5/9, Z-up, front = Blender -Y = glTF +Z (the lamp hangs out over the street on the front).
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
OUTDIR=os.path.join(REPO,"assets","props","street"); RDIR=os.path.join(REPO,"renders","art","town","banner")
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

# ---------------- street banner ----------------
# growth.gd _street_banners: pole 4.8 m, crossbar, one flat cloth 0.85 x 1.8 in a LIVERY colour. Cloth faces across the street.
# Here: front = Blender -Y = glTF +Z = the cloth face the street sees; crossbar runs along X. WEAR: t1 a rag on a stick, t2 a dyed banner, t3 a heraldic banner.
def tri(cx,z,w,h,k,th=.03,y=0.0):
    # vertical triangle in the XZ plane, base (width w) at height z, apex h BELOW it; thickness th along Y
    a=th/2; me=bpy.data.meshes.new("t")
    v=[(-w/2,-a,0),(w/2,-a,0),(0,-a,-h),(-w/2,a,0),(w/2,a,0),(0,a,-h)]
    me.from_pydata(v,[],[(0,1,2),(3,5,4),(0,3,4,1),(1,4,5,2),(2,5,3,0)]); me.update()
    o=bpy.data.objects.new("t",me); o.location=(cx,y,z); return link(o,k)
def cloth(cx,ztop,w,h,k,th=.03,y=0.0): return box(cx,y,ztop-h/2,w,th,h,k)
def stand_off(M0,zbar,barw,k,off):
    # the crossbar + cloth hang IN FRONT of the pole (toward the street), carried on two arms, so the pole no longer hides the cloth
    for o in set(bpy.data.objects)-M0: o.location.y-=off
    for z in(zbar,zbar-.1): box(0,-off/2,z,.07,off+.06,.07,k)
def both(fn):
    fn(-.03); fn(.03)
def street_banner(t):
    r=random.Random(700+t)
    if t==1:
        post(0,0,3.3,"gray",lean=.05,w=.15)
        for i in range(6): a=i*1.05+r.random()*.3; ball(.3*math.cos(a),.3*math.sin(a),.07,.1+.04*r.random(),"stone2",(1,1,.7))
        M0=set(bpy.data.objects); box(0,0,2.98,.62,.07,.06,"wood2",rot=(0,0,.07)); box(0,0,2.55,.2,.2,.05,"rope")
        box(0,-.03,2.9,.17,.17,.04,"rope"); box(0,-.02,2.78,.14,.12,.03,"rope")
        for sx in(-.22,0,.22): box(sx,-.045,2.93,.04,.03,.12,"rope",rot=(0,0,.1))
        cloth(-.03,2.95,.62,.78,"cloth",th=.025)
        box(.2,-.02,2.45,.22,.025,.2,"patch",rot=(0,.1,0)); box(-.15,-.02,2.7,.16,.025,.14,"patch",rot=(0,-.06,0))
        for i,(x,l) in enumerate(((-.27,.2),(-.12,.34),(.04,.16),(.19,.28))):
            box(x-.03,0,2.17-l/2+.02,.12,.022,l,"cloth",rot=(0,0,.05*(i-1.5)))
        box(.37,0,2.95-.32,.05,.02,.62,"cloth",rot=(0,0,-.12)); stand_off(M0,2.98,.62,"wood2",.26)
    elif t==2:
        box(0,0,.12,.56,.56,.24,"stone"); box(0,0,2.2,.17,.17,4.0,"wood2"); box(0,0,4.22,.24,.24,.07,"wood3")
        for z in(.5,1.9,3.3): box(0,0,z,.2,.2,.05,"iron")
        M0=set(bpy.data.objects); box(0,0,3.9,1.15,.075,.075,"wood3")
        for sx in(-1,1):
            box(sx*.58,0,3.9,.05,.1,.1,"iron"); box(sx*.12,-.07,3.82,.05,.04,.18,"iron",rot=(0,sx*.7,0))
        for x in(-.34,-.11,.11,.34): box(x,-.045,3.84,.05,.025,.08,"iron")
        cloth(0,3.82,.85,1.45,"red",th=.035)
        both(lambda y:(box(0,y,3.82-.72,.14,.025,1.2,"cream"),box(0,y,3.82-1.38,.85,.025,.1,"cream")))
        for sx in(-1,1):
            box(sx*.45,-.03,2.28,.025,.025,.38,"cream"); ball(sx*.45,-.03,2.07,.04,"cream")
        stand_off(M0,3.9,1.15,"iron",.32)
        box(0,-.32,.3,.14,.02,.18,"cream")
    else:
        box(0,0,.18,.82,.82,.36,"stone"); box(0,0,.5,.6,.6,.28,"stone2"); box(0,-.31,.5,.3,.02,.17,"gold")
        cone(0,0,2.6,.095,.058,4.2,"iron",seg=12)
        for z in(.95,1.9,2.85,3.8): cone(0,0,z,.125,.125,.09,"iron",seg=12)
        cone(0,0,4.7,.13,.04,.14,"gold",seg=8); ball(0,0,4.82,.07,"gold")
        M0=set(bpy.data.objects); box(0,0,4.45,1.5,.055,.055,"iron")
        for sx in(-1,1): ball(sx*.76,0,4.45,.065,"gold"); box(sx*.5,-.07,4.34,.04,.04,.2,"iron",rot=(0,sx*.7,0))
        for x in(-.4,-.14,.14,.4): box(x,-.05,4.38,.04,.025,.1,"gold")
        top=4.33; W_=1.05; H_=1.85
        cloth(0,top,W_,H_,"red",th=.035)
        for sx in(-1,1): tri(sx*W_/4,top-H_,W_/2,.34,"red",th=.035)
        def emblem(y):
            for sx in(-1,1): box(sx*(W_/2-.04),y,top-H_/2,.06,.025,H_,"gold")
            box(0,y,top-.04,W_,.025,.07,"gold")
            for sx in(-1,1): box(sx*W_/4,y,top-H_-.02,.06,.025,.28,"gold",rot=(0,-sx*.9,0)) if False else None
            box(0,y,top-.9,.14,.025,.95,"cream"); box(0,y,top-.62,.58,.025,.14,"cream")
            ball(0,y,top-.45,.06,"gold",(1,.2,1))
        both(emblem)
        for i in range(9): box(-W_/2+.06+i*(W_-.12)/8,-.03,top-H_-.03,.05,.03,.07,"gold")
        for sx in(-1,1): box(sx*.5,-.03,top-.25,.02,.02,.34,"gold"); ball(sx*.5,-.03,top-.46,.045,"gold")
        stand_off(M0,4.45,1.5,"iron",.4)
BUILDERS={f"street_banner_t{t}":(lambda t=t: street_banner(t)) for t in(1,2,3)}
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
            before=set(bpy.data.objects); BUILDERS[f"street_banner_t{t}"]()
            newo=[o for o in bpy.data.objects if o not in before and o.type=='MESH']
            lo=min((o.matrix_world@Vector(c))[2] for o in newo for c in o.bound_box)
            for o in newo: o.location.x+=(i-1)*gap; o.location.z-=min(lo,0)
        bpy.context.view_layer.update()
        for i in range(3): H.append(res[ORDER[i]][2])
        assert H[0]<H[1]<H[2], f"tier heights do not grow {H}"
        [disc((i_-1)*gap,0,1.25) for i_ in range(3)]; s=bpy.context.scene; s.render.resolution_x=1536; s.render.resolution_y=768
        d=32.0; cam((0,-.2,2.4),d,28,10)
        frac=[h_/(2*d*(18/50)*(768/1536)) for h_ in H]; print("SHEET tier height / sheet height",[round(f,3) for f in frac])
        assert min(frac)>=0.16, f"ladder sheet subjects too small {frac}"
        render_to(os.path.join(RDIR,"street_banner_tiers_side_by_side.png"),0.02)
    print("DONE",{k:[round(x,2) for x in v] for k,v in res.items()})
main()
