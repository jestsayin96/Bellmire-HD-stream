"""Mr E 19 Dec: the market's roofs were tilted the wrong way (ridges came out as valleys, lean-tos drained to
the back). Mirrors every tilted slab in the shipped GLBs about its own middle height, which reverses the slope.
Run once per model:  blender -b -noaudio -P tools/art/flip_market_roofs.py -- <in.glb> <out.glb>
"""
import sys
import bpy, bmesh

src, dst = sys.argv[sys.argv.index("--") + 1:][:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
total = 0
for ob in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
    if not any(k in ob.name for k in ("cloth", "trim", "rope")):
        continue
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    at = {}                                   # position -> faces touching it
    for f in bm.faces:
        for v in f.verts:
            at.setdefault(tuple(round(c, 4) for c in v.co), []).append(f)
    seen = set()
    flip = []
    for f in bm.faces:
        if f.index in seen:
            continue
        stack, island = [f], []
        seen.add(f.index)
        while stack:
            g = stack.pop()
            island.append(g)
            for v in g.verts:
                for h in at[tuple(round(c, 4) for c in v.co)]:
                    if h.index not in seen:
                        seen.add(h.index)
                        stack.append(h)
        big = max(island, key=lambda g: g.calc_area())
        n = big.normal
        verts = {v for g in island for v in g.verts}
        along = [n.dot(v.co) for v in verts]
        # a slab (thin across its big face), sloping front-to-back: neither flat nor a wall
        if max(along) - min(along) < 0.14 and 0.35 < abs(n.z) < 0.985 and abs(n.x) < 0.2 and big.calc_area() > 0.02:
            flip.append((island, verts))
    for island, verts in flip:
        mid = (max(v.co.z for v in verts) + min(v.co.z for v in verts)) / 2.0
        for v in verts:
            v.co.z = 2.0 * mid - v.co.z
        bmesh.ops.reverse_faces(bm, faces=island)
    total += len(flip)
    bm.normal_update()
    bm.to_mesh(ob.data)
    bm.free()
    print("FLIP", ob.name, len(flip))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_yup=True)
print("FLIPPED", total, dst)
