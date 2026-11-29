"""_staffprobe - MEASURE every candidate for the TIER-5 ARTIFACT STAFF before authoring one.

  blender -b -noaudio -P tools/art/_staffprobe.py -- --repo <repo> --packs <packs>

WHY THIS RUNS FIRST. Rule 3 (Mr. E, 16 Nov): use the packs on disk before
generating a mesh. The pack walk this run found exactly two staves that are
not already spent on tiers 1-4: Quaternius RPG Characters (CC0)
`Only Weapons/Wizard_Staff.fbx` and `Cleric_Staff.fbx`. This script measures
them, the mesh they would REPLACE (the enemy skeleton's staff, which gear.gd
hands a viewer at tier 5 today), and two SHIPPED artifact meshes as the
control, so the choice is made on numbers and a picture, not on taste.

WHAT A PASS LOOKS LIKE IF THE SUBJECT IS ABSENT: an import that silently
fails leaves zero meshes and every bound 0.0, so `n_meshes` and `tris` are
reported per candidate and a zero in either is a RED, not a small number.
"""
import os, sys, json, argparse
import bpy
from mathutils import Vector

def argv():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--repo", required=True)
    p.add_argument("--packs", required=True)
    p.add_argument("--out", default="")
    return p.parse_args(a)

def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def imported_meshes(before):
    return [o for o in bpy.context.scene.objects
            if o.type == "MESH" and o.name not in before]

def measure(objs):
    """World-space bounds from the EVALUATED depsgraph. Trap 3: an inactive
    object never gets matrix_world evaluated on its own, so we take
    matrix_world @ each bound_box corner explicitly."""
    dg = bpy.context.evaluated_depsgraph_get()
    lo = Vector(( 1e18,  1e18,  1e18))
    hi = Vector((-1e18, -1e18, -1e18))
    tris = 0
    mats = set()
    n = 0
    for o in objs:
        oe = o.evaluated_get(dg)
        me = oe.to_mesh()
        if me is None:
            continue
        n += 1
        me.calc_loop_triangles()
        tris += len(me.loop_triangles)
        for ms in o.material_slots:
            if ms.material:
                mats.add(ms.material.name)
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            for i in range(3):
                lo[i] = min(lo[i], w[i]); hi[i] = max(hi[i], w[i])
        oe.to_mesh_clear()
    if n == 0:
        return {"n_meshes": 0, "tris": 0, "RED": "no mesh imported"}
    dim = [hi[i] - lo[i] for i in range(3)]
    return {
        "n_meshes": n, "tris": tris, "materials": sorted(mats),
        "lo": [round(v, 4) for v in lo], "hi": [round(v, 4) for v in hi],
        "dim": [round(v, 4) for v in dim],
        "longest_axis": "xyz"[dim.index(max(dim))],
        "length": round(max(dim), 4),
        "slenderness": round(max(dim) / max(1e-6, sorted(dim)[1]), 2),
    }

def load(path):
    wipe()
    before = {o.name for o in bpy.context.scene.objects}
    lp = path.lower()
    try:
        if lp.endswith(".fbx"):
            bpy.ops.import_scene.fbx(filepath=path)
        elif lp.endswith((".glb", ".gltf")):
            bpy.ops.import_scene.gltf(filepath=path)
        elif lp.endswith(".obj"):
            bpy.ops.wm.obj_import(filepath=path)
        else:
            return {"RED": "unknown ext"}
    except Exception as e:
        return {"RED": "import raised: %s" % e}
    objs = imported_meshes(before)
    m = measure(objs)
    m["path"] = path
    return m

def main():
    a = argv()
    R, PK = a.repo, a.packs
    QRC = os.path.join(PK, "quaternius_rpg_characters_CC0",
                       "RPG Characters - Nov 2020", "FBX", "Only Weapons")
    SKA = os.path.join(R, "addons", "kaykit_character_pack_skeletons",
                       "Assets", "gltf")
    ART = os.path.join(R, "assets", "gear", "artifact")
    DUN = os.path.join(R, "assets", "gear", "dungeon")

    targets = {
        # the two live pack candidates
        "cand_wizard_staff":  os.path.join(QRC, "Wizard_Staff.fbx"),
        "cand_cleric_staff":  os.path.join(QRC, "Cleric_Staff.fbx"),
        # what gear.gd hands a viewer at tier 5 TODAY - an enemy's weapon
        "current_t5_skeleton_staff": os.path.join(SKA, "Skeleton_Staff.gltf"),
        # the rung below it, so a candidate must beat THIS to be a ladder
        "t3_dungeon_staff_rare":     os.path.join(DUN, "staff_rare.glb"),
        # shipped artifact controls - the tier-5 language already in the game
        "ctrl_sword_golden":  os.path.join(ART, "sword_golden.glb"),
        "ctrl_sceptre_golden":os.path.join(ART, "sceptre_golden.glb"),
        "ctrl_spear_golden":  os.path.join(ART, "spear_golden.glb"),
    }

    out = {}
    for k, p in targets.items():
        if not os.path.exists(p):
            out[k] = {"RED": "missing on disk", "path": p}
            continue
        out[k] = load(p)

    reds = {k: v.get("RED") for k, v in out.items() if "RED" in v}
    res = {"measured": out, "reds": reds, "n_red": len(reds)}
    txt = json.dumps(res, indent=1)
    print("STAFFPROBE_JSON_BEGIN")
    print(txt)
    print("STAFFPROBE_JSON_END")
    if a.out:
        os.makedirs(os.path.dirname(a.out), exist_ok=True)
        open(a.out, "w").write(txt)

main()
