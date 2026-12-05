"""_houseprobe - measure mk_house_a..d before authoring any tier. Art lane, 29 Nov 2026.
   blender -b -noaudio -P tools/art/_houseprobe.py -- --repo <repo>
Reports, per house: node count, tris, world bounds off the EVALUATED depsgraph,
every material name (the engine's _dress() API), Door_ markers, and the
per-material y-extent so roof vs wall vs base is measured, not guessed."""
import bpy, sys, os, json, collections

def arg(name, dflt=None):
    a = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    return a[a.index(name)+1] if name in a else dflt

REPO = arg("--repo", r"C:\hd adventure\bellmire-art")

def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def bounds_of(objs):
    import mathutils
    dg = bpy.context.evaluated_depsgraph_get()
    lo = [1e9]*3; hi = [-1e9]*3; tris = 0
    for o in objs:
        if o.type != 'MESH':
            continue
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        tris += sum(max(0, len(p.vertices)-2) for p in me.polygons)
        mw = oe.matrix_world
        for v in me.vertices:
            w = mw @ v.co
            for i in range(3):
                lo[i] = min(lo[i], w[i]); hi[i] = max(hi[i], w[i])
        oe.to_mesh_clear()
    return lo, hi, tris

out = {}
for tag in ["a", "b", "c", "d"]:
    path = os.path.join(REPO, "assets", "buildings", "mk_house_%s.glb" % tag)
    if not os.path.isfile(path):
        out[tag] = {"missing": path}; continue
    wipe()
    bpy.ops.import_scene.gltf(filepath=path)
    objs = list(bpy.context.scene.objects)
    bpy.context.view_layer.update()
    lo, hi, tris = bounds_of(objs)
    mats = collections.Counter()
    myext = {}
    dg = bpy.context.evaluated_depsgraph_get()
    for o in objs:
        if o.type != 'MESH':
            continue
        oe = o.evaluated_get(dg); me = oe.to_mesh(); mw = oe.matrix_world
        # per-polygon material -> y extent
        for p in me.polygons:
            mi = p.material_index
            nm = o.data.materials[mi].name if mi < len(o.data.materials) and o.data.materials[mi] else "<none>"
            key = nm.split(".")[0]
            mats[key] += 1
            e = myext.setdefault(key, [1e9, -1e9, 0])
            for vi in p.vertices:
                y = (mw @ me.vertices[vi].co)[2]   # Blender Z = UP after glTF import (Y-up -> Z-up). Indexing [1] here measured DEPTH and called it height - caught before any geometry was designed.
                e[0] = min(e[0], y); e[1] = max(e[1], y)
            e[2] += 1
        oe.to_mesh_clear()
    doors = [o.name for o in objs if o.name.startswith("Door_")]
    out[tag] = {
        "nodes": len(objs), "tris": tris,
        "bounds_lo": [round(v, 4) for v in lo], "bounds_hi": [round(v, 4) for v in hi],
        "dims": [round(hi[i]-lo[i], 4) for i in range(3)],
        "mat_polys": dict(mats.most_common()),
        "mat_z_up": {k: [round(v[0], 3), round(v[1], 3), v[2]] for k, v in sorted(myext.items())},
        "door_nodes": doors,
        "images": len(bpy.data.images),
    }
dest = os.path.join(REPO, "renders", "art", "town", "_houseprobe.json")
os.makedirs(os.path.dirname(dest), exist_ok=True)
open(dest, "w").write(json.dumps(out, indent=1))
print("WROTE", dest)
for k, v in out.items():
    print(k, v.get("dims"), "tris", v.get("tris"), "doors", v.get("door_nodes"), "imgs", v.get("images"))
