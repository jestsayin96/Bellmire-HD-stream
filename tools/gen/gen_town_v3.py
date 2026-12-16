#!/usr/bin/env python3
"""Bellmire v3 town layout generator (Dec 15 2026). Writes data/town/bellmire.json (format bellmire-town/1).
Plan: a market town on a GRID. Walled rounded rectangle 356 x 200 m; gates W/E on High Street, N/S on King's Way.
A big cobbled square (80 x 64) in the middle with a ring street round it; houses face the roads they stand on.
x east, z south (north is -z). Run: python3 tools/gen/gen_town_v3.py  (then JESTS: validate with tools/gen/check_town_v3.py)"""
import json, math, random, sys, os
random.seed(20261215)
AX, AZ, WN = 178.0, 100.0, 4.0          # wall half extents + superellipse exponent
SQ = (-40.0, -36.0, 40.0, 28.0)          # square x0,z0,x1,z1
SQC = (0.0, -4.0)
RING = (-47.0, -43.0, 47.0, 35.0)        # ring street centreline rect
RING_W, AVE_W, ST_W = 7.0, 9.0, 6.0
HALF = {"a": (4.41, 4.85), "b": (2.64, 3.55), "c": (4.63, 5.5), "d": (4.43, 6.05)}
OFF = {"a": (0.0, 0.01), "b": (0.0, 0.0), "c": (0.0, 0.09), "d": (0.0, 0.03)}
LM = {"lm_hall": ((6.9, 7.85), (1.92, -0.02)), "lm_chapel": ((4.98, 9.8), (0.0, 1.92)),
      "lm_barracks": ((10.98, 7.07), (0.0, -0.05)), "lm_windmill": ((2.83, 2.71), (0.0, 0.0)),
      "lm_workshop": ((4.98, 7.07), (0.0, -0.05))}
# Mr E's rule: the brown thatched a + b cottages only (c and d read as the "Tarzan house")
SHAPES = {"market": ["a", "a", "b"], "craft": ["a", "a", "b"], "keep": ["a", "b", "a"], "garrison": ["a", "b", "a"],
          "temple": ["a", "a", "b"], "mill": ["a", "a", "a"], "homes_s": ["a", "a", "b"], "homes_w": ["a", "a", "b"]}

roads = []   # dict id, pts, width, kind
def road(pts, w, kind): roads.append({"pts": [list(p) for p in pts], "width": w, "kind": kind})
# avenues
road([(-AX, -4), (RING[0], -4)], AVE_W, "high"); road([(RING[2], -4), (AX, -4)], AVE_W, "high")
road([(0, -AZ), (0, RING[1])], AVE_W, "kings"); road([(0, RING[3]), (0, AZ)], AVE_W, "kings")
# ring (each side separately, extended by half width so corners close)
h = RING_W / 2
road([(RING[0] - h, RING[1]), (RING[2] + h, RING[1])], RING_W, "ring"); road([(RING[0] - h, RING[3]), (RING[2] + h, RING[3])], RING_W, "ring")
road([(RING[0], RING[1]), (RING[0], RING[3])], RING_W, "ring"); road([(RING[2], RING[1]), (RING[2], RING[3])], RING_W, "ring")
ZN, ZS = -79.0, 73.5
road([(-140, ZN), (140, ZN)], ST_W, "street"); road([(-140, ZS), (140, ZS)], ST_W, "street")
for x in (-135, -85, 85, 135): road([(x, ZN), (x, ZS)], ST_W, "street")

def obb(c, ax, az, hx, hz): return (c, ax, az, hx, hz)
def corners(o):
    c, ax, az, hx, hz = o
    return [(c[0] + sx * ax[0] * hx + sz * az[0] * hz, c[1] + sx * ax[1] * hx + sz * az[1] * hz) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
def overlap(a, b, pad=0.0):
    for ax in (a[1], a[2], b[1], b[2]):
        pa = [p[0] * ax[0] + p[1] * ax[1] for p in corners(a)]
        pb = [p[0] * ax[0] + p[1] * ax[1] for p in corners(b)]
        if max(pa) + pad <= min(pb) or max(pb) + pad <= min(pa): return False
    return True
def road_obbs():
    out = []
    for r in roads:
        for (x0, z0), (x1, z1) in zip(r["pts"], r["pts"][1:]):
            L = math.hypot(x1 - x0, z1 - z0); u = ((x1 - x0) / L, (z1 - z0) / L); n = (-u[1], u[0])
            out.append(obb(((x0 + x1) / 2, (z0 + z1) / 2), u, n, L / 2, r["width"] / 2))
    return out
ROADS = road_obbs()
SQUARE_O = obb(((SQ[0] + SQ[2]) / 2, (SQ[1] + SQ[3]) / 2), (1, 0), (0, 1), (SQ[2] - SQ[0]) / 2, (SQ[3] - SQ[1]) / 2)
def in_wall(p, m=7.0): return (abs(p[0]) / (AX - m)) ** WN + (abs(p[1]) / (AZ - m)) ** WN <= 1.0

def district_at(x, z, on_ring):
    if on_ring: return "market"
    if z < -50 and abs(x) < 85: return "keep"
    if x < -85: return "garrison" if z < -4 else "mill"
    if x > 85: return "temple" if z < -4 else "homes_s"
    if z > 35: return "craft" if x < 0 else "homes_s"
    return "homes_w" if x < 0 else "temple"

plots = []
def eff(shape, lm=False):
    if lm:
        (hx, hz), (ox, oz) = LM[shape]
    else:
        (hx, hz), (ox, oz) = HALF[shape], OFF[shape]
    return hx, hz, ox, oz
def make(shape, cx, cz, yaw, district, lm=False, back=False):
    hx, hz, ox, oz = eff(shape, lm)
    ex, ez = hx * 1.1 + 0.4, hz * 1.1 + 0.4
    ax = (math.cos(yaw), -math.sin(yaw)); az = (math.sin(yaw), math.cos(yaw))
    pad = 0.0
    o_eff = obb((cx, cz), ax, az, ex + pad, ez + pad)
    return {"shape": shape, "centre": (cx, cz), "yaw": yaw, "district": district, "lm": lm, "obb": o_eff, "raw": (hx, hz),
            "pos": (cx - ax[0] * ox - az[0] * oz, cz - ax[1] * ox - az[1] * oz), "ex": ex, "ez": ez, "back": back}
def fits(p, pad=0.5, lm_pad=0.0):
    o = p["obb"]
    if not all(in_wall(c) for c in corners(o)): return False
    if overlap(o, SQUARE_O, 0.5): return False
    for r in ROADS:
        if overlap(o, r, 0.7): return False
    for q in plots:
        if overlap(o, q["obb"], pad): return False
    return True
def frontage(r, side, tmin=None, tmax=None, dfn=None, skip=0.30, ring=False):
    pts = r["pts"]; hw = r["width"] / 2
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        L = math.hypot(x1 - x0, z1 - z0); u = ((x1 - x0) / L, (z1 - z0) / L); n = (-u[1] * side, u[0] * side)
        t = 3.0
        while t < L - 3.0:
            for _ in range(3):
                bx = (x0 + u[0] * t, z0 + u[1] * t)
                dist = dfn(bx[0], bx[1]) if dfn else "homes_w"
                shape = random.choice(SHAPES[dist])
                hxr, hzr = HALF[shape]
                f = (-n[0], -n[1]); yaw = math.atan2(f[0], f[1])
                c = (bx[0] + n[0] * (hw + 2.3 + hzr), bx[1] + n[1] * (hw + 2.3 + hzr))
                # centre along-road on this slot (width hxr)
                c = (c[0] + u[0] * (hxr * 1.1 + 0.4), c[1] + u[1] * (hxr * 1.1 + 0.4))
                p = make(shape, c[0], c[1], yaw, dist)
                if fits(p):
                    if random.random() > skip: plots.append(p)
                    t += 2 * (hxr * 1.1 + 0.4) + 1.4
                    break
                shape = "b" if shape != "b" else "a"
            else:
                t += 3.0
                continue
            continue

# ---- landmarks first
# Door gap: a landmark door stands 0.8 m in front of its footprint, so the footprint front is LMGAP-0.8 from the kerb. LMGAP=2.3 puts the door 1.5 m
# from the road edge like every other facade (D93 DOOR_TOL is 2.0; the old 2.4+0.1*hz gap left the four landmark doors 2.4-3.1 m out).
LMGAP = 2.3
def lmplot(shape, cx, cz, yaw, dist):
    p = make(shape, cx, cz, yaw, dist, lm=True)
    assert fits(p, 0.5), ("landmark does not fit", shape, cx, cz)
    plots.append(p)
lmplot("lm_hall", -26.0, RING[1] - RING_W / 2 - LMGAP - 7.85, 0.0, "keep")
lmplot("lm_chapel", RING[2] + RING_W / 2 + LMGAP + 9.8, -22.0, -math.pi / 2, "temple")
lmplot("lm_barracks", -110.0, -4 - AVE_W / 2 - LMGAP - 7.07, 0.0, "garrison")
lmplot("lm_workshop", -55.0, ZS - ST_W / 2 - LMGAP - 7.07, 0.0, "craft")
# windmill stands apart, west of the west cross street, facing it
lmplot("lm_windmill", -135 - ST_W / 2 - 2.6 - 2.8, 30.0, math.pi / 2, "mill")

DF = lambda x, z: district_at(x, z, False)
ringd = lambda x, z: "market"
by = {"ring": [], "high": [], "kings": [], "street": []}
for r in roads: by[r["kind"]].append(r)
for r in by["ring"]:
    frontage(r, 1, dfn=ringd); frontage(r, -1, dfn=ringd)
for r in by["high"] + by["kings"]:
    frontage(r, 1, dfn=DF); frontage(r, -1, dfn=DF)
for r in by["street"]:
    frontage(r, 1, dfn=DF); frontage(r, -1, dfn=DF)
# drop ring houses that sit INSIDE the ring (square side): frontage side fill made both sides - keep only ones outside the square rect
plots = [p for p in plots if not overlap(p["obb"], SQUARE_O, 0.0)]
# keep houses off the inner side of the ring: inner side would be between ring and square (3.5 m) - already blocked by fits()

# levels by distance from the square
plots.sort(key=lambda p: (0 if p["lm"] else 1, math.hypot(p["centre"][0] - SQC[0], p["centre"][1] - SQC[1])))
n = len([p for p in plots if not p["lm"]]); k = 0
for p in plots:
    if p["lm"]: p["level"] = 1; continue
    f = k / max(1, n); k += 1
    p["level"] = 1 if f < 0.40 else 3 if f < 0.55 else 5 if f < 0.70 else 7 if f < 0.82 else 9 if f < 0.92 else 11

out = {"format": "bellmire-town/1", "units": "metres; positions are [x, z] on the ground plane; yaw in degrees, 0 = facing +Z",
       "source": "tools/gen/gen_town_v3.py (Dec 15 2026): authored grid town, square + ring street + avenues; READ by town.gd _authored_layout",
       "wall": {"ax": AX, "az": AZ, "n": WN, "gates": [[-AX, -4], [AX, -4], [0, -AZ], [0, AZ]]},
       "square": {"id": "square", "poly": [[SQ[0], SQ[1]], [SQ[2], SQ[1]], [SQ[2], SQ[3]], [SQ[0], SQ[3]]], "centre": list(SQC), "level": 1, "centrepiece": "well"},
       "roads": [], "buildings": [], "sites": [], "patches": []}
for i, r in enumerate(roads):
    out["roads"].append({"id": "road_%03d" % (i + 1), "pts": r["pts"], "width": r["width"], "level": 1, "kind": r["kind"]})
for i, p in enumerate(plots):
    yawd = math.degrees(p["yaw"]); hx, hz = p["raw"]
    f = (math.sin(p["yaw"]), math.cos(p["yaw"]))
    b = {"id": "b%03d" % (i + 1), "shape": p["shape"], "district": p["district"], "pos": [round(p["pos"][0], 2), round(p["pos"][1], 2)],
         "yaw": round(yawd, 2), "half": [hx, hz], "off": list(eff(p["shape"], p["lm"])[2:]),
         "door": [round(p["centre"][0] + f[0] * (hz + 0.8), 2), round(p["centre"][1] + f[1] * (hz + 0.8), 2)], "level": p["level"]}
    if p["lm"]: b["landmark"] = p["shape"]
    out["buildings"].append(b)
# Layout audit (Dec 16 2026, docs/LAYOUT_AUDIT_FOR_FIXER.md): at their largest tier these two houses would overlap road_006
# (ends at x=+-50.5, width 7, round end cap). Nudge each directly away from the road end, i.e. along its own axis (b031 east, b035 west),
# yaw unchanged; the door moves with the house. Sideways (+-z) does not clear the end cap; a radial move clears it but pushes b031's
# door 2.2 m from the kerb (D93 DOOR_TOL is 2.0). Along the axis both clear the road and keep the doors 1.65 m / 0.47 m from the kerb.
NUDGE = {"b031": (1.7, 0.0), "b035": (-1.8, 0.0)}
for b in out["buildings"]:
    if b["id"] in NUDGE:
        dx, dz = NUDGE[b["id"]]
        b["pos"] = [round(b["pos"][0] + dx, 2), round(b["pos"][1] + dz, 2)]
        b["door"] = [round(b["door"][0] + dx, 2), round(b["door"][1] + dz, 2)]
path = os.path.join(os.path.dirname(__file__), "..", "..", "data", "town", "bellmire.json")
json.dump(out, open(path, "w"), indent=1)
import collections
print("plots", len(plots), collections.Counter(p["district"] for p in plots), collections.Counter(b["level"] for b in out["buildings"]))
