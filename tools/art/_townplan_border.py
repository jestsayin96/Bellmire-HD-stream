
import bpy,sys,os,json,numpy as np
OUT=sys.argv[sys.argv.index("--")+1]
res={}
for k in ("tq","top","sq"):
  for t in (1,2,3):
    im=bpy.data.images.load(os.path.join(OUT,"town_t%d_%s.png"%(t,k))); w,h=im.size
    a=np.array(im.pixels[:],dtype=np.float32).reshape(h,w,4)
    b=np.concatenate([a[0],a[-1],a[:,0],a[:,-1]])
    res["t%d_%s"%(t,k)]={"border_px":len(b),"border_alpha_gt_0.05":int((b[:,3]>0.05).sum()),"town_px":int((a[...,3]>0.5).sum()),"nonblank":bool((a[...,3]>0.5).sum()>1000)}
json.dump(res,open(os.path.join(OUT,"verify2.json"),"w"),indent=1)
