"""_wellsig_gate - WELL SIGNATURE gate. Compares the shipped renders (props on) to a no-props build
(WELL_SIG=0, same generator) and requires: every tier moved >= FLOOR px through front OR side OR back,
footprint (x,y dims) grew <= 0.05 m, 3 or more prop parts, no border alpha. RED ON EMPTY.
  blender -b -noaudio -P tools/art/_wellsig_gate.py -- <repo_with_sig> <repo_nosig>"""
import bpy, sys, os, json
import numpy as np
a = sys.argv[sys.argv.index("--")+1:]
R1, R0 = a[0], a[1]
FLOOR = 500
def load(p):
    im = bpy.data.images.load(p); w, h = im.size
    return np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)
rep1 = json.load(open(os.path.join(R1,"renders","art","town","_report.json")))
rep0 = json.load(open(os.path.join(R0,"renders","art","town","_report.json")))
out = {}; ok = True
for t in ("well_t1","well_t2","well_t3"):
    px = {}
    for v in ("front","three_quarter","side","back"):
        A = load(os.path.join(R1,"renders","art","town",t,v+".png")); B = load(os.path.join(R0,"renders","art","town",t,v+".png"))
        if A.shape != B.shape: px[v] = -1; continue
        px[v] = int((np.abs(A[...,:3]-B[...,:3]).max(axis=2) > 0.04).sum() + (np.abs(A[...,3]-B[...,3]) > 0.5).sum())
    d1, d0 = rep1["tiers"][t]["dims"], rep0["tiers"][t]["dims"]
    grow = [round(d1[0]-d0[0],3), round(d1[1]-d0[1],3), round(d1[2]-d0[2],3)]
    border = max(v["border_alpha_px"] for v in rep1["tiers"][t]["views"].values())
    nprop = rep1["tiers"][t]["n_parts"] - rep0["tiers"][t]["n_parts"]
    best = max(px.values())
    good = best >= FLOOR and max(grow[0], grow[1]) <= 0.05 and nprop >= 3 and border == 0
    ok = ok and good
    out[t] = {"moved_px": px, "best": best, "footprint_growth": grow, "prop_parts": nprop, "border": border, "ok": good}
print("WELLSIG " + json.dumps({"verdict": "GREEN" if ok else "RED", "tiers": out}))
