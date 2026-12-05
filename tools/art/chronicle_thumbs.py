
import bpy, sys, os, json
import numpy as np
src, out = sys.argv[sys.argv.index("--")+1:][:2]
os.makedirs(out, exist_ok=True)
res = {}
def load(p):
    im = bpy.data.images.load(p); w,h = im.size
    a = np.array(im.pixels[:], dtype=np.float32).reshape(h,w,4)[::-1]  # top-down
    return a
def save(a, p):
    h,w,_ = a.shape
    im = bpy.data.images.new(os.path.basename(p), w, h, alpha=True)
    im.pixels = a[::-1].reshape(-1).tolist()
    im.filepath_raw = p; im.file_format='PNG'; im.save()
def resize(a, w, h):
    # area average via box filter on integer-ish grid using index mapping
    H,W,_ = a.shape
    ys = (np.arange(h+1)*H/h).astype(int); xs = (np.arange(w+1)*W/w).astype(int)
    o = np.zeros((h,w,4),np.float32)
    for j in range(h):
        row = a[ys[j]:max(ys[j+1],ys[j]+1)]
        for i in range(w):
            o[j,i] = row[:, xs[i]:max(xs[i+1],xs[i]+1)].reshape(-1,4).mean(0)
    return o
for t in (1,2,3):
    a = load(os.path.join(src, f"town_t{t}_tq.png"))
    H,W,_ = a.shape
    # crop to 2:1 banner, centred slightly low (buildings sit below horizon)
    cw = int(W*0.60); ch = cw//2   # tight on the town: stays inside the ground ellipse
    x0 = (W-cw)//2; y0 = (H-ch)//2
    c = a[y0:y0+ch, x0:x0+cw]
    c[...,3] = 1.0
    for name,(w,h) in {"":(320,160),"_sm":(128,64)}.items():
        o = resize(c,w,h)
        p = os.path.join(out, f"town_t{t}{name}.png"); save(o,p)
        # verify
        chk = load(p)
        opaque = float((chk[...,3]>0.99).mean())
        border = np.concatenate([chk[0],chk[-1],chk[:,0],chk[:,-1]])
        border_clear = float((border[:,3]<0.01).mean())
        # variance: fail if flat
        sd = float(chk[...,:3].std())
        res[os.path.basename(p)] = dict(size=[w,h], opaque=round(opaque,4), border_clear=round(border_clear,4), std=round(sd,4), src=[W,H])
        assert opaque>0.99 and sd>0.03, ("BLANK/FLAT", p, opaque, sd)
json.dump(res, open(os.path.join(out,"verify.json"),"w"), indent=1)
print("OK")
