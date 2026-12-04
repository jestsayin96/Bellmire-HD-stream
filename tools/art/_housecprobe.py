"""Probe mk_house_c so shape "c"'s SHAPES row is MEASURED, not inherited.

Shape b's t2_cut (5.90) was chosen because b is a TIMBER townhouse whose stone
footing stops at 3.0. c is a different animal - RockTrim is 15064 of its 35508
polys - so b's reasoning does not transfer and b's number must not either.
What this prints, and nothing else:
  - every object, its world z range, poly count and dominant material
  - exactly what roof_objs() would pull out as the roof assembly (RED ON EMPTY)
  - for a grid of candidate cuts: resulting wall-top, per-material WALL area
    surviving below the cut, and whether the window glass band survives whole.
A cut that beheads the glazing leaves blind walls; a cut above the eaves leaves
t2 the same height as t3. Both are visible only if measured before building.
"""
import bpy, bmesh, sys, os, json, math, collections

def arg(n, d=None):
    a = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    return a[a.index(n)+1] if n in a and a.index(n)+1 < len(a) else d

REPO  = arg("--repo", r"C:\hd adventure\bellmire-art")
SHAPE = arg("--shape", "c")
BASE  = os.path.join(REPO, "assets", "buildings", "mk_house_%s.glb" % SHAPE)
OUT   = os.path.join(REPO, "renders", "art", "town",
                     "_houseprobe_%s_cut.json" % SHAPE)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=BASE)
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.context.scene.objects:
    if o.type == 'MESH':
        o.select_set(True)
if bpy.context.selected_objects:
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.make_single_user(object=True, obdata=True,
                                    material=False, animation=False)
for o in bpy.context.scene.objects:
    o.select_set(o.type == 'MESH')
bpy.context.view_layer.objects.active = [o for o in bpy.context.scene.objects
                                         if o.type == 'MESH'][0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

def meshes():
    return [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.data.polygons]

def matname(o, p):
    mi = p.material_index
    m = o.data.materials[mi] if mi < len(o.data.materials) else None
    return (m.name if m else "").split(".")[0]

R = {"shape": SHAPE, "base": os.path.basename(BASE), "objects": [],
     "roof_assembly": [], "cuts": {}, "errors": []}

lo = [1e9]*3; hi = [-1e9]*3
for o in meshes():
    zs = [(o.matrix_world @ v.co).z for v in o.data.vertices]
    xs = [(o.matrix_world @ v.co).x for v in o.data.vertices]
    ys = [(o.matrix_world @ v.co).y for v in o.data.vertices]
    lo = [min(lo[0],min(xs)), min(lo[1],min(ys)), min(lo[2],min(zs))]
    hi = [max(hi[0],max(xs)), max(hi[1],max(ys)), max(hi[2],max(zs))]
    c = collections.Counter(matname(o,p) for p in o.data.polygons)
    R["objects"].append({"name": o.name, "z": [round(min(zs),3), round(max(zs),3)],
                         "polys": len(o.data.polygons),
                         "dom": c.most_common(1)[0][0],
                         "mats": dict(c.most_common(4))})
R["bounds"] = {"lo": [round(v,4) for v in lo], "hi": [round(v,4) for v in hi],
               "dims": [round(hi[i]-lo[i],4) for i in range(3)]}

# --- exactly roof_objs()' rule, copied so the probe answers the same question
roofs = []
for o in meshes():
    tot = len(o.data.polygons)
    if o.name.split("__")[-1].startswith("Roof_"):
        roofs.append(o); continue
    n = sum(1 for p in o.data.polygons if matname(o,p) == "MI_RoundTiles")
    if n*2 > tot:
        roofs.append(o)
R["roof_assembly"] = [{"name": o.name,
                       "z": [round(min((o.matrix_world@v.co).z for v in o.data.vertices),3),
                             round(max((o.matrix_world@v.co).z for v in o.data.vertices),3)],
                       "polys": len(o.data.polygons)} for o in roofs]
if not roofs:
    R["errors"].append("RED ON EMPTY: roof_objs() rule selects NO object - t2 is not buildable")
rset = set(roofs)
R["roof_min_z"] = (round(min(min((o.matrix_world@v.co).z for v in o.data.vertices)
                            for o in roofs), 3) if roofs else None)

# --- per-candidate-cut: WALL area (near-vertical faces) by material below cut
glass = [p for o in meshes() for p in o.data.polygons if matname(o,p) == "MI_WindowGlass"]
if not glass:
    R["errors"].append("RED ON EMPTY: no MI_WindowGlass polys - glazing test is vacuous")
gz = []
for o in meshes():
    for p in o.data.polygons:
        if matname(o,p) == "MI_WindowGlass":
            gz += [(o.matrix_world @ o.data.vertices[i].co).z for i in p.vertices]
R["glass_band"] = [round(min(gz),3), round(max(gz),3)] if gz else None

for cut in [4.5, 5.0, 5.5, 5.9, 6.3, 6.8, 7.4, 8.0, 8.6, 9.5]:
    per = collections.Counter(); walltop = -1e9; nface = 0
    gsurv = 0; gtot = 0
    for o in meshes():
        if o in rset:
            continue
        for p in o.data.polygons:
            vz = [(o.matrix_world @ o.data.vertices[i].co).z for i in p.vertices]
            nm = matname(o, p)
            if nm == "MI_WindowGlass":
                gtot += 1
                if max(vz) <= cut: gsurv += 1
            if max(vz) > cut:
                continue
            nface += 1
            walltop = max(walltop, max(vz))
            nz = (o.matrix_world.to_3x3() @ p.normal)
            if abs(nz.z) < 0.5:              # near-vertical => wall, not roof/floor
                per[nm] += p.area
    tot = sum(per.values())
    R["cuts"]["%.2f" % cut] = {
        "faces_below": nface,
        "wall_top_below_cut": round(walltop, 3) if nface else None,
        "wall_area": {k: round(v, 2) for k, v in per.most_common()},
        "wall_area_pct": {k: round(100.0*v/tot, 1) for k, v in per.most_common()} if tot else {},
        "glass_polys_surviving": "%d/%d" % (gsurv, gtot),
    }

os.makedirs(os.path.dirname(OUT), exist_ok=True)
json.dump(R, open(OUT, "w"), indent=1)
print("WROTE", OUT)
print(json.dumps({"bounds": R["bounds"], "roof": [r["name"] for r in R["roof_assembly"]],
                  "roof_min_z": R["roof_min_z"], "glass_band": R["glass_band"],
                  "errors": R["errors"]}, indent=1))
