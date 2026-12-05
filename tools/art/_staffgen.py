"""_staffgen - THE TIER-5 ARTIFACT STAFF. Derived from a cleared pack, not authored from nothing.

  blender -b -noaudio -P tools/art/_staffgen.py -- --repo <repo> --packs <packs>

WHY IT IS NEEDED. Measured this run off `scripts/gear.gd`, not remembered:
  - `const SKA := "res://addons/kaykit_character_pack_skeletons/Assets/gltf/"`
    SKA is the ENEMY SKELETON character pack.
  - `"staff":        {... "kit":[DUN+staff_common, DUN+staff_uncommon,
                                DUN+staff_rare, KIT+staff_B,
                                SKA+"Skeleton_Staff.gltf"]}`
  - `"quarterstaff": {... kit[4] = SKA+"Skeleton_Staff.gltf"}`
    So TWO kinds hand a viewer **the skeleton enemy's own staff** as the
    legendary tier-5 they spent months of points on. Its material is literally
    named `skeleton` and is shared with the enemy body. That is the exact
    thing Mr. E means by "viewers will not spend points on slop", and
    condition is the RECEIPT for what they paid for.
  - `assets/gear/artifact/` holds nine golden meshes. NO STAFF.

WHY IT IS DERIVED AND NOT AUTHORED, AND WHY *THIS* SOURCE. Rule 3 says use the
packs first, so the packs were walked (79 staff/rod/mage hits) and the only two
staves not already spent on tiers 1-4 were measured against each other, against
the mesh they replace, and against three SHIPPED artifact controls
(`tools/art/_staffprobe.py`, `renders/art/staff/_probe.json`):
    cand_wizard_staff   1286 tris  len 2.6024  x 0.3737  y 0.3737  <- RADIAL
    cand_cleric_staff   1704 tris  len 2.9323  x 0.7957  y 0.0790  <- FLAT 10:1
THE MEASUREMENT DECIDED IT. The cleric staff is ten times wider than it is
thick, which is the WAND'S OWN FAULT that `_sceptregen.py` already diagnosed and
paid for: a silhouette that depends on which way the head faces reads front and
back and VANISHES SIDE ON. The wizard staff is radially symmetric to four
decimal places (0.3737 == 0.3737), so no viewing angle can hide its head.
Quaternius ships no _Golden staff, so the gold is MINE and is declared as mine.

WHAT IS THEIRS AND WHAT IS MINE, for docs/art/ASSET_SOURCES.md:
  THEIRS  the mesh - Quaternius "RPG Characters" (Nov 2020), CC0,
          FBX/Only Weapons/Wizard_Staff.fbx, 1286 triangles, unmodified topology.
  MINE    the uniform rescale to 2.00 units, the re-origin to the grip, the
          three-material partition, and every material value. Reproducible by
          re-running this file; the numbers are constants below, not magic.

WEAR IS A RECEIPT (rule 2). Tier 5, so nothing is second-hand: the gold is
bright, the stone is saturated, no chips and no patina. The lower rungs stay
the dungeon pack's painted wood - that is the ladder.

WHAT THIS GATE CANNOT SEE, said out loud: it checks geometry and the material
PARTITION, so it would pass a staff whose head is ugly, and it cannot tell
whether the thing reads in a fist. That is what `_staffcarry.py` is for, and
nothing here is a substitute for looking at that render.
"""
import os
import sys
import math
import argparse

import bpy
from mathutils import Vector

NAME = "staff_golden"
OUT = os.path.join("assets", "gear", "artifact", NAME + ".glb")
SRC = os.path.join("quaternius_rpg_characters_CC0", "RPG Characters - Nov 2020",
                   "FBX", "Only Weapons", "Wizard_Staff.fbx")

# LENGTH, DERIVED NOT GUESSED. `hand_scale()` has no arm for ART+"staff_" and
# falls through `begins_with(ART)` to 0.6, so 2.00 units lands at 1.20 m -
# the same number the sceptre was solved for, and the same shape the shipped
# sword_golden has (reimports at z -0.383 .. 1.919, len 2.302).
TARGET_LEN = 2.00
# GRIP AT THE ORIGIN. Measured off the shipped sceptre: lo.z -0.2284 of 2.1326
# = 10.71% below the pivot. Same fraction here, so the fist sits in the same
# place on the shaft as the one artifact mesh already solved for this slot.
GRIP_FRAC = 0.1071

# COLOURS AND FINISH ARE THE SCEPTRE'S, AND THEY ARE INHERITED ON PURPOSE -
# they were paid for over three passes there and both pieces are arcane tier 5.
# metallic is LOW (0.30): `_goldcontrol.py` measured the shipped golden set and
# found it reads bright BECAUSE it is barely metallic - metallic 1.0 with no
# environment to reflect has no highlight and renders as a flat dark stick.
GOLD = (0.95, 0.76, 0.30, 1.0)
LEATH = (0.20, 0.14, 0.10, 1.0)
# Saturated and dimmed, not emissive-white: at emission 1.20 the sceptre's
# stone blew out to a WHITE cap and every number stayed green, because a blown
# highlight IS bright and brightness is what p90_luma measures.
STONE = (0.30, 0.58, 1.00, 1.0)

MATS = (("staff_gold", GOLD, 0.30, 0.35, 0.0),
        ("staff_grip", LEATH, 0.0, 0.80, 0.0),
        ("staff_stone", STONE, 0.0, 0.10, 0.45))
I_GOLD, I_GRIP, I_STONE = 0, 1, 2


def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def bounds(ob):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    pts = [ob.matrix_world @ Vector(c) for c in ev.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--packs", required=True)
    a = ap.parse_args(argv)

    src = os.path.join(a.packs, SRC)
    if not os.path.exists(src):
        raise SystemExit("STAFFGEN FAIL - source missing: %s" % src)

    wipe()
    bpy.ops.import_scene.fbx(filepath=src)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if len(meshes) != 1:
        raise SystemExit("STAFFGEN FAIL - expected 1 source mesh, got %d" % len(meshes))
    ob = meshes[0]
    ob.name = NAME
    ob.data.name = NAME

    # Bake the import's own transform down so every number below is in the
    # mesh's own axes and nothing is hiding in an object matrix.
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    lo, hi = bounds(ob)
    span = hi - lo
    src_len = max(span)
    axis = list(span).index(src_len)
    if axis != 2:
        raise SystemExit("STAFFGEN FAIL - source long axis is %s, not Z: span %s"
                         % ("xyz"[axis], span))

    # 1. uniform rescale to the derived length
    s = TARGET_LEN / src_len
    ob.scale = (s, s, s)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    # 2. re-origin: shaft axis on x=y=0, grip GRIP_FRAC below the pivot
    lo, hi = bounds(ob)
    cx = (lo.x + hi.x) / 2.0
    cy = (lo.y + hi.y) / 2.0
    dz = -(lo.z + TARGET_LEN * GRIP_FRAC)
    ob.location = (-cx, -cy, dz)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)

    # 3. MATERIAL PARTITION, DRIVEN BY MEASURED GEOMETRY NOT BY TASTE.
    me = ob.data
    me.materials.clear()
    for nm, col, metal, rough, emit in MATS:
        m = bpy.data.materials.new(nm)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = col
        b.inputs["Metallic"].default_value = metal
        b.inputs["Roughness"].default_value = rough
        if emit:
            b.inputs["Emission Color"].default_value = col
            b.inputs["Emission Strength"].default_value = emit
        me.materials.append(m)

    lo, hi = bounds(ob)
    # per-face centroid height and radius off the shaft axis
    cen = []
    for p in me.polygons:
        c = Vector((0, 0, 0))
        for vi in p.vertices:
            c += me.vertices[vi].co
        c /= len(p.vertices)
        cen.append((p, c.z, math.hypot(c.x, c.y)))
    radii = sorted(r for _, _, r in cen)
    shaft_r = radii[len(radii) // 2]          # median radius == the shaft
    # THE HEAD is the upper run of faces that are FATTER than the shaft. The
    # threshold is derived from the mesh (1.6x its own median radius), so it
    # travels with the source instead of being a number typed in here.
    head_r = shaft_r * 1.6
    head_z = min([z for _, z, r in cen if r > head_r] or [hi.z])
    # THE GRIP is the hand's own band: the fist is ~0.15 across and the slot
    # runs 0.18 past the hand bone, so 0.33 of shaft at the pivot is what a
    # hand actually covers, centred on the origin.
    grip_lo, grip_hi = -0.165, 0.165

    n = [0, 0, 0]
    for p, z, r in cen:
        if z >= head_z and r > head_r:
            p.material_index = I_STONE
        elif grip_lo <= z <= grip_hi:
            p.material_index = I_GRIP
        else:
            p.material_index = I_GOLD
        n[p.material_index] += 1

    # RED ON EMPTY. A three-material artifact is a CLAIM; an empty bucket means
    # the claim has nothing behind it, so zero is a FAIL and not a small number.
    for i, nm in enumerate(m[0] for m in MATS):
        if n[i] == 0:
            raise SystemExit("STAFFGEN FAIL - material '%s' got ZERO faces "
                             "(partition is empty, not subtle): counts %s" % (nm, n))

    # 4. THE SAME GATE THE SCEPTRE SHIPPED UNDER - long axis +Z, grip at origin
    lo, hi = bounds(ob)
    span = hi - lo
    if len(me.vertices) < 100:
        raise SystemExit("STAFFGEN FAIL - no geometry (%d verts)" % len(me.vertices))
    if not (span.z > span.x * 3 and span.z > span.y * 3):
        raise SystemExit("STAFFGEN FAIL - long axis is not +Z: span %s" % (span,))
    if lo.z < -0.30 or lo.z > -0.05:
        raise SystemExit("STAFFGEN FAIL - grip is not at the origin: min z %.3f" % lo.z)
    # radial symmetry is the WHOLE REASON this source was chosen - assert it
    # survived the transform rather than trusting that it did
    aniso = max(span.x, span.y) / max(1e-6, min(span.x, span.y))
    if aniso > 1.35:
        raise SystemExit("STAFFGEN FAIL - head is no longer radial: x %.4f y %.4f "
                         "ratio %.2f" % (span.x, span.y, aniso))

    dst = os.path.join(a.repo, OUT)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    for o in bpy.context.scene.objects:
        o.select_set(o is ob)
    bpy.context.view_layer.objects.active = ob
    # Default Y-up conversion, same as the sceptre: Blender writes (x, z, -y)
    # and import_scene.gltf reads back (x, -z, y), so the axis every held_rot
    # number in gear.gd was solved against is preserved.
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB',
                              use_selection=True, export_apply=True)

    print("STAFFGEN OK verts=%d faces=%d src_len=%.4f scale=%.4f len_z=%.3f "
          "minz=%.3f maxz=%.3f wide=%.3f aniso=%.3f shaft_r=%.4f head_r=%.4f "
          "head_z=%.3f faces_gold=%d faces_grip=%d faces_stone=%d bytes=%d"
          % (len(me.vertices), len(me.polygons), src_len, s, span.z, lo.z, hi.z,
             max(span.x, span.y), aniso, shaft_r, head_r, head_z,
             n[I_GOLD], n[I_GRIP], n[I_STONE], os.path.getsize(dst)))


if __name__ == "__main__":
    main()
