
import os, json
from PIL import Image
W,H,Q=112,156,82
src_root=r"C:\hd adventure\bellmire-sup\renders\art\minibosses"
out=r"C:\hd adventure\bellmire-art\icons\beasts"
keys=["mower","shearman","hammerman"]
mf=json.load(open(os.path.join(out,"_manifest.json")))
res={}
for k in keys:
    im=Image.open(os.path.join(src_root,k,"front.png")).convert("RGBA")
    a=im.getchannel("A"); assert a.getbbox(), k+" blank source"
    im=im.crop(im.getbbox()); im.thumbnail((W,H),Image.LANCZOS)
    c=Image.new("RGBA",(W,H),(0,0,0,0)); c.paste(im,((W-im.width)//2,H-im.height),im)
    dst=os.path.join(out,k+".webp"); c.save(dst,"WEBP",quality=Q,method=6)
    v=Image.open(dst).convert("RGBA"); al=v.getchannel("A")
    opaque=sum(1 for p in al.getdata() if p>200)
    border=[al.getpixel((x,0)) for x in range(W)]+[al.getpixel((x,H-1)) for x in range(W)]+[al.getpixel((0,y)) for y in range(H)]+[al.getpixel((W-1,y)) for y in range(H)]
    # sides/top must be clear; bottom row may touch (feet planted)
    side=[al.getpixel((0,y)) for y in range(H)]+[al.getpixel((W-1,y)) for y in range(H)]+[al.getpixel((x,0)) for x in range(W)]
    assert opaque>1500, (k,opaque)
    res[k]=dict(size=v.size,opaque=opaque,max_side_border_alpha=max(side),bytes=os.path.getsize(dst))
    if k not in mf["keys"]: mf["keys"].append(k)
mf["keys"]=sorted(mf["keys"]) if mf["keys"]==sorted(mf["keys"][:-3]+[]) else mf["keys"]
mf["count"]=len(mf["keys"])
mf["bytes"]=sum(os.path.getsize(os.path.join(out,f)) for f in os.listdir(out) if f.endswith(".webp"))
assert mf["bytes"]<1024*1024, mf["bytes"]
json.dump(mf,open(os.path.join(out,"_manifest.json"),"w"),indent=1)
res["manifest"]=dict(count=mf["count"],bytes=mf["bytes"])
# contact sheet for looking
names=mf["keys"]
sheet=Image.new("RGBA",(W*3+40,H+20),(52,40,28,255))
for i,k in enumerate(keys):
    t=Image.open(os.path.join(out,k+".webp")).convert("RGBA"); sheet.paste(t,(10+i*(W+10),10),t)
sheet=sheet.resize((sheet.width*3,sheet.height*3),Image.NEAREST)
sheet.convert("RGB").save(r"C:\hd adventure\bellmire-art\renders\beasts_new3_sheet.png")
print(json.dumps(res))
