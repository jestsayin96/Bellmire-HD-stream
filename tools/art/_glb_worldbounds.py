
import bpy, sys, glob, json, os
from mathutils import Vector
out = sys.argv[sys.argv.index("--")+1]
files = sorted(glob.glob(sys.argv[sys.argv.index("--")+2] + "/*.glb"))
res = {}
for f in files:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    try:
        bpy.ops.import_scene.gltf(filepath=f)
    except Exception as e:
        res[os.path.basename(f)] = "ERR " + str(e)[:80]; continue
    mn = Vector((1e9,)*3); mx = Vector((-1e9,)*3); n = 0
    for o in bpy.context.scene.objects:
        if o.type != 'MESH': continue
        n += 1
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            for i in range(3):
                mn[i] = min(mn[i], w[i]); mx[i] = max(mx[i], w[i])
    # blender Z-up after import: x width, y depth, z height
    res[os.path.basename(f)] = {"w": round(mx.x-mn.x,2), "d": round(mx.y-mn.y,2), "h": round(mx.z-mn.z,2),
        "zmin": round(mn.z,2), "cx": round((mx.x+mn.x)/2,2), "cy": round((mx.y+mn.y)/2,2), "meshes": n}
json.dump(res, open(out, "w"))
