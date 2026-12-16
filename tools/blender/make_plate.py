# Plate armour for the realistic heroes, cut from the outfit's own surface so it keeps its bone weights.
#   blender -b --factory-startup --python make_plate.py -- <outfit.gltf> <out.glb>
# The output is derived from a Quaternius mesh, so it stays in assets/local_only/ (git-ignored).
import bpy, bmesh, sys
from mathutils import Vector

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")

def material(name, rgb, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1.0)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    m.use_backface_culling = False
    return m

steel = material("Steel", (0.40, 0.43, 0.48), 0.75, 0.38)
cloth = material("Heraldry", (0.45, 0.04, 0.04), 0.0, 0.85)

def bone_pos(name):
    return arm.matrix_world @ arm.data.bones[name].head_local

def weight(obj, v, bones):
    return sum(g.weight for g in v.groups if obj.vertex_groups[g.group].name in bones)

def shell(name, source, bones, keep, push, mat, smooth=6):
    """copy the part of `source` weighted to `bones` and passing keep(world pos), inflate it"""
    obj = next(o for o in meshes if o.name.endswith(source))
    new = obj.copy()
    new.data = obj.data.copy()
    new.name = name
    bpy.context.collection.objects.link(new)
    ok = [weight(new, v, bones) >= 0.45 and keep(new.matrix_world @ v.co) for v in new.data.vertices]
    bm = bmesh.new()
    bm.from_mesh(new.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for i, v in enumerate(bm.verts) if not ok[i]], context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    # plate does not fold like cloth: iron the creases out, then stand it off the body
    edge = {v for v in bm.verts if v.is_boundary}
    bm.normal_update()
    body = [(v.co.copy(), v.normal.copy()) for v in bm.verts]
    for _ in range(smooth):
        bmesh.ops.smooth_vert(bm, verts=[v for v in bm.verts if v not in edge], factor=0.5,
                              use_axis_x=True, use_axis_y=True, use_axis_z=True)
    # ironing shrinks a limb: every vertex must still stand outside where the cloth was
    for v, (co, n) in zip(bm.verts, body):
        depth = (v.co - co).dot(n)
        if depth < 0.0:
            v.co -= n * depth
        v.co += n * push
    for f in bm.faces:
        f.material_index = 0
        f.smooth = True
    bm.to_mesh(new.data)
    bm.free()
    new.data.materials.clear()
    new.data.materials.append(mat)
    print("SHELL", name, "verts", len(new.data.vertices))
    return new

def z_between(lo, hi):
    return lambda p: lo <= p.z <= hi

TORSO = {"spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"}
pelvis, neck = bone_pos("pelvis").z, bone_pos("neck_01").z
knee, ankle = bone_pos("calf_l").z, bone_pos("foot_l").z
parts = [
    shell("Plate_Breast", "_Body", TORSO, z_between(pelvis + 0.14, neck - 0.01), 0.022, steel),
    shell("Plate_Fauld", "_Body_Belts", {"pelvis", "spine_01", "spine_02"}, z_between(0.0, 9.0), 0.012, steel, 2),
    shell("Plate_Cuisse", "_Legs", {"thigh_l", "thigh_r"}, z_between(knee + 0.04, pelvis - 0.08), 0.016, steel),
    shell("Plate_Greave", "_Legs", {"calf_l", "calf_r"}, z_between(ankle + 0.03, knee - 0.02), 0.020, steel),
    shell("Plate_Rerebrace", "_Arms", {"upperarm_l", "upperarm_r"}, z_between(0.0, 9.0), 0.012, steel),
]

# a cape from the shoulders to the calves, hung behind the back (+Y in Blender)
rows, cols = 12, 7
top, bottom = neck - 0.04, knee - 0.12
back = max((o.matrix_world @ v.co).y for o in meshes for v in o.data.vertices
           if 1.0 < (o.matrix_world @ v.co).z < 1.55 and abs((o.matrix_world @ v.co).x) < 0.12)
verts, faces = [], []
for r in range(rows):
    t = r / (rows - 1)
    half = 0.17 + 0.13 * t
    for c in range(cols):
        u = c / (cols - 1) * 2 - 1
        verts.append((u * half, back + 0.05 + 0.13 * t - 0.035 * u * u, top + (bottom - top) * t))
for r in range(rows - 1):
    for c in range(cols - 1):
        a = r * cols + c
        faces.append((a, a + cols, a + cols + 1, a + 1))
me = bpy.data.meshes.new("Cape")
me.from_pydata(verts, [], faces)
cape = bpy.data.objects.new("Plate_Cape", me)
bpy.context.collection.objects.link(cape)
me.materials.append(cloth)
for f in me.polygons:
    f.use_smooth = True
chain = [("spine_03", top), ("spine_02", top - 0.14), ("spine_01", pelvis + 0.14), ("pelvis", pelvis - 0.05)]
groups = {n: cape.vertex_groups.new(name=n) for n, _ in chain}
for i, v in enumerate(me.vertices):
    z = v.co.z
    if z >= chain[0][1]:
        groups[chain[0][0]].add([i], 1.0, "REPLACE")
    elif z <= chain[-1][1]:
        groups[chain[-1][0]].add([i], 1.0, "REPLACE")
    else:
        for (a, za), (b, zb) in zip(chain, chain[1:]):
            if za >= z >= zb:
                k = (za - z) / (za - zb)
                groups[a].add([i], 1.0 - k, "REPLACE")
                groups[b].add([i], k, "REPLACE")
                break
cape.parent = arm
cape.modifiers.new("arm", "ARMATURE").object = arm
parts.append(cape)

for o in meshes:
    bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False, export_apply=False)
print("WROTE", out)
