
import bpy, sys, os, json
import numpy as np
src, out = sys.argv[sys.argv.index("--")+1:][:2]
os.makedirs(out, exist_ok=True)
def load(p):
    im = bpy.data.images.load(p); w,h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h,w,4)[::-1]
def save(a, p):
    h,w,_ = a.shape
    im = bpy.data.images.new(os.path.basename(p), w, h, alpha=True)
    im.pixels = a[::-1].reshape(-1).tolist()
    im.filepath_raw = p; im.file_format='PNG'; im.save()
def box(a, s):
    H,W,_ = a.shape
    a = a[:H//(H//s)*(H//s)] if False else a
    f = H//s
    a = a[:f*s,:f*s]
    return a.reshape(s,f,s,f,4).mean((1,3))
res={}; tiles=[]
for t in (1,2,3):
    a = load(os.path.join(src,f"town_t{t}_top.png"))
    H,W,_=a.shape
    # opaque bbox of town to find content
    op = a[...,3]>0.5
    ys,xs = np.where(op)
    bb=(int(xs.min()),int(ys.min()),int(xs.max()),int(ys.max()))
    # square crop centred on bbox
    cx=(bb[0]+bb[2])//2; cy=(bb[1]+bb[3])//2
    side=min(max(bb[2]-bb[0],bb[3]-bb[1]), H, W)
    x0=max(0,min(W-side,cx-side//2)); y0=max(0,min(H-side,cy-side//2))
    c=a[y0:y0+side,x0:x0+side].copy(); c[...,3]=1.0
    yy,xx=np.mgrid[0:side,0:side]; rr=np.hypot(xx-side/2,yy-side/2)/(side/2)
    ring=c[(rr>0.80)&(rr<0.90)][:,:3]; ground=np.median(ring,axis=0)
    out_m=(rr>0.985)&(c[...,:3].mean(-1)<0.03)
    c[out_m,:3]=ground
    res[f"t{t}_ground"]=[round(float(g),3) for g in ground]
    res[f"t{t}"]=dict(src=[W,H],bbox=bb,crop=[x0,y0,side])
    for s in (512,256):
        # resample to s via nearest-grid index then box: use integer factor of side via pad-crop
        f=side//s; cc=c[:f*s,:f*s]
        o=cc.reshape(s,f,s,f,4).mean((1,3)); o[...,3]=1.0
        p=os.path.join(out,f"map_t{t}_{s}.png"); save(o,p)
        chk=load(p); opaque=float((chk[...,3]>0.99).mean()); sd=float(chk[...,:3].std())
        bord=np.concatenate([chk[0],chk[-1],chk[:,0],chk[:,-1]])
        edge_lum=float(bord[:,:3].mean()); 
        res[f"t{t}"][f"{s}"]=dict(opaque=round(opaque,4),std=round(sd,4),edge_lum=round(edge_lum,3))
        corners=[chk[0,0],chk[0,-1],chk[-1,0],chk[-1,-1]]
        cl=max(float(x[:3].mean()) for x in corners)
        cmin=min(float(x[:3].mean()) for x in corners)
        res[f"t{t}"][f"{s}"]["corner_min_lum"]=round(cmin,3)
        assert opaque>0.99 and sd>0.03, ("BLANK",p,opaque,sd)
        assert cmin>0.15, ("BLACK CORNER",p,cmin)
        if s==256: tiles.append(o)
sheet=np.concatenate(tiles,axis=1); save(sheet,os.path.join(out,"sheet_t1_t2_t3.png"))
json.dump(res,open(os.path.join(out,"verify.json"),"w"),indent=1); print("OK")
