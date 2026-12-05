"""_chapelmods - measure ONLY the modules chapelgen will actually place, and
report each one's own bounds and material names. Background blender only.

  blender -b -noaudio -P tools/art/_chapelmods.py -- --out <json>

WHY: the chapel ladder's tower, windows and panes have to LINE UP, and the
pack's names say nothing about span. `Roof_Tower_RoundTiles` may be square,
rectangular or a spire; choosing a tower footprint off the NAME is the exact
mistake that put a window lattice into the Hall's tier-1 wall. Bounds come off
the evaluated depsgraph (trap 3). RED ON EMPTY: a module that loads with no
mesh is an error, not an absent row.
"""
import argparse, json, os, sys
import bpy
from mathutils import Vector

PACK = (r"C:\hd adventure\_packs\Medieval_Village_MegaKit"
        r"\Medieval Village MegaKit[Standard]\glTF")

WANT = ["Roof_RoundTiles_8x8", "Roof_RoundTiles_8x10", "Roof_RoundTiles_8x12", "Roof_RoundTiles_8x14", "Roof_Front_Brick8", "Roof_Front_Brick6", "WindowShutters_Thin_Round_Open", "WindowShutters_Thin_Round_Closed", "WindowShutters_Wide_Round_Open", "Prop_Chimney", "Door_4_Round", "Floor_UnevenBrick", "Roof_Modular_RoundTiles",
        "Roof_Tower_RoundTiles", "Roof_RoundTiles_6x8", "Roof_RoundTiles_6x12",
        "Roof_RoundTiles_6x14", "Roof_RoundTiles_6x4", "Roof_RoundTiles_6x6",
        "Wall_UnevenBrick_Straight", "Wall_Plaster_Straight",
        "Corner_Exterior_Wood", "Corner_Exterior_Brick",
        "Wall_UnevenBrick_Window_Thin_Round", "Wall_Plaster_Window_Thin_Round",
        "Wall_Plaster_Window_Wide_Round", "Wall_UnevenBrick_Window_Wide_Round",
        "Window_Thin_Round1", "Window_Wide_Round1",
        "Wall_UnevenBrick_Door_Round", "Wall_Plaster_Door_Round",
        "Door_1_Round", "Door_2_Round", "DoorFrame_Round_Brick",
        "Prop_MetalFence_Ornament", "Stairs_Exterior_Straight_Center",
        "Prop_ExteriorBorder_Straight1"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    rep = {"pack": PACK, "mods": {}, "errors": []}
    for name in WANT:
        p = os.path.join(PACK, name + ".gltf")
        if not os.path.isfile(p):
            rep["errors"].append("MISSING %s" % name)
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=p)
        objs = [o for o in bpy.data.objects if o.type == 'MESH']
        if not objs:
            rep["errors"].append("NO MESH %s" % name)
            continue
        bpy.context.view_layer.objects.active = objs[0]
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        pts = []
        for o in objs:
            oe = o.evaluated_get(dg)
            for c in oe.bound_box:
                pts.append(oe.matrix_world @ Vector(c))
        mn = Vector((min(q.x for q in pts), min(q.y for q in pts), min(q.z for q in pts)))
        mx = Vector((max(q.x for q in pts), max(q.y for q in pts), max(q.z for q in pts)))
        rep["mods"][name] = {
            "min": [round(v, 4) for v in mn], "max": [round(v, 4) for v in mx],
            "dims": [round(mx.x - mn.x, 4), round(mx.y - mn.y, 4), round(mx.z - mn.z, 4)],
            "n_tri": sum(len(o.data.polygons) for o in objs),
            "n_mesh": len(objs),
            "mats": sorted({sl.material.name for o in objs for sl in o.material_slots
                            if sl.material is not None}),
        }
    with open(a.out, "w") as f:
        json.dump(rep, f, indent=1)
    print("CHAPELMODS " + json.dumps({"n": len(rep["mods"]), "errors": rep["errors"]}))


main()
