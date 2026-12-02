"""_bowmeasure - MEASURE THE REAL AXES OF EVERY CANDIDATE BOW BEFORE ROTATING ANY OF THEM.

  blender -b -noaudio -P tools/art/_bowmeasure.py -- --repo <repo> --packs <packs>

WHY THIS EXISTS. scripts/gear.gd KINDS["bow"]["kit"] hands out
assets/gear/bow_A_withString.gltf at tiers 1, 2, 3 AND 4 - the same string four
times, measured in source, not remembered. A viewer who paid four tiers of
points gets the tier-1 mesh. The fix is pack-derived bodies, and the ONLY way
to drop one in with no engine change is to author it on bow_A_withString's own
axes, because held_rot carries that path at Vector3.ZERO today.

So the shipped bow is the RULER. Nothing is rotated until this prints its span
and the pack candidates' spans. RED ON EMPTY: a model that imports zero
vertices is a FAIL, not a zero-span pass.
"""
import os, sys, json, argparse
import bpy

def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)

def measure(path):
    clear()
    before = set(bpy.data.objects)
    ext = os.path.splitext(path)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext == ".obj":
        bpy.ops.wm.obj_import(filepath=path)
    else:
        return {"path": path, "ERROR": "unknown ext " + ext}
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    if not meshes:
        return {"path": path, "ERROR": "RED ON EMPTY - imported no mesh"}
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    tris = 0
    for ob in meshes:
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ev.matrix_world
        for v in me.vertices:
            pts.append(mw @ v.co)
        tris += len(me.loop_triangles) if me.loop_triangles else 0
        ev.to_mesh_clear()
    if not pts:
        return {"path": path, "ERROR": "RED ON EMPTY - zero vertices"}
    xs = [p.x for p in pts]; ys = [p.y for p in pts]; zs = [p.z for p in pts]
    span = (max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs))
    order = sorted(zip(span, "XYZ"), reverse=True)
    return {
        "path": path,
        "meshes": len(meshes),
        "mesh_names": [o.name for o in meshes][:8],
        "verts": len(pts),
        "span": [round(s, 4) for s in span],
        "long_axis": order[0][1],
        "thin_axis": order[2][1],
        "min": [round(min(xs),4), round(min(ys),4), round(min(zs),4)],
        "max": [round(max(xs),4), round(max(ys),4), round(max(zs),4)],
        "origin_frac_on_long": None,
    }

def main():
    argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--packs", required=True)
    a = ap.parse_args(argv)
    R, P = a.repo, a.packs
    targets = [
        ("SHIPPED_t1_t4_bow_A", os.path.join(R, "assets/gear/bow_A_withString.gltf")),
        ("SHIPPED_t5_golden",   os.path.join(R, "assets/gear/artifact/bow_golden.glb")),
        ("pack_medwep_Wooden",  os.path.join(P, "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Wooden.fbx")),
        ("pack_medwep_Wooden2", os.path.join(P, "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Wooden2.fbx")),
        ("pack_medwep_Evil",    os.path.join(P, "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Evil.fbx")),
        ("pack_medwep_Golden",  os.path.join(P, "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Golden.fbx")),
        ("pack_rpgchar_Ranger", os.path.join(P, "quaternius_rpg_characters_CC0/RPG Characters - Nov 2020/FBX/Only Weapons/Ranger_Bow.fbx")),
        ("pack_rpgitems_Wooden",os.path.join(P, "quaternius_ultimate_rpg_items_CC0/Ultimate RPG Items Pack - Aug 2019/FBX/Bow_Wooden.fbx")),
        ("pack_rpgitems_Golden",os.path.join(P, "quaternius_ultimate_rpg_items_CC0/Ultimate RPG Items Pack - Aug 2019/FBX/Bow_Golden.fbx")),
    ]
    out = []
    for name, path in targets:
        if not os.path.exists(path):
            out.append({"name": name, "path": path, "ERROR": "MISSING ON DISK"})
            continue
        try:
            r = measure(path)
        except Exception as e:
            r = {"path": path, "ERROR": "%s: %s" % (type(e).__name__, e)}
        r["name"] = name
        out.append(r)
    print("BOWMEASURE " + json.dumps(out, indent=1))

if __name__ == "__main__":
    main()
