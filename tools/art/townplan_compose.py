
import bpy, sys, os, json
import numpy as np
argv=sys.argv[sys.argv.index("--")+1:]; OUT=argv[0]
def ld(p):
    im=bpy.data.images.load(p); w,h=im.size
    a=np.array(im.pixels[:],dtype=np.float32).reshape(h,w,4); return a
rep={}; fail=[]
for kind in ("tq","top","sq"):
    row=[]
    for t in (1,2,3):
        p=os.path.join(OUT,"town_t%d_%s.png"%(t,kind)); a=ld(p)
        opaque=float((a[...,3]>0.5).mean()); lum=a[...,:3].mean(2)
        b=np.concatenate([a[0],a[-1],a[:,0],a[:,-1]])
        rep["t%d_%s"%(t,kind)]={"size":list(a.shape[1::-1]),"opaque":round(opaque,4),"lum_std":round(float(lum.std()),4),"border_alpha_min":round(float(b[:,3].min()),3),"border_lum_std":round(float(b[:,:3].mean(1).std()),4)}
        if opaque<0.99 or lum.std()<0.02: fail.append(p)
        row.append(a)
    h=min(r.shape[0] for r in row); 
    comp=np.concatenate([r[:h] for r in row],axis=1)
    im=bpy.data.images.new("c_"+kind,comp.shape[1],comp.shape[0],alpha=True); im.pixels=comp.ravel().tolist()
    im.filepath_raw=os.path.join(OUT,"TIERS_123_%s.png"%kind); im.file_format="PNG"; im.save()
rep["fail"]=fail
json.dump(rep,open(os.path.join(OUT,"verify.json"),"w"),indent=1)
print("OK" if not fail else "FAIL",fail)
