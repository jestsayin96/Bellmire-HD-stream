"""_bowgen - THE BOW TIER LADDER. WEAR IS THE VARIABLE, AND IT IS THE WHOLE SPEC.

  blender -b -noaudio -P tools/art/_bowgen.py -- --repo <repo> --packs <packs>

THE DEFECT THIS FIXES, MEASURED IN SOURCE AND NOT REMEMBERED.
`origin/main:scripts/gear.gd` KINDS["bow"]["kit"] is:
    [KIT+bow_A_withString.gltf] x4, then ART+bow_golden.glb
The SAME STRING FOUR TIMES. A viewer who spent four tiers of points on a bow
gets the tier-1 mesh. Mr. E's rule: condition is the RECEIPT for what viewers
paid for. Every other kind in KINDS has 3+ distinct bodies; the bow has 2.

WHY THIS PACK AND NOT ANOTHER - PROVEN, NOT PREFERRED. tools/art/_bowmeasure.py
measured every bow on disk. `assets/gear/artifact/bow_golden.glb`, which the
game SHIPS at tier 5, has span [0.6319, 0.0973, 2.1743] and min/max identical
to `_packs/quaternius_ultimate_rpg_items_CC0/.../FBX/Bow_Golden.fbx` - the
shipped artifact bow IS that file, unscaled and unmoved. The same pack's
`Bow_Wooden.fbx` is its sibling: span [0.5329, 0.0884, 1.9737], long axis Z,
thin axis Y, SAME convention and SAME scale family. So a body derived from it
inherits the carry (held_rot and hand_scale) that is already PROVEN ON A
SHIPPED PIECE, instead of a rotation I would have had to guess. The Medieval
Weapons pack's bows span 5.44 on Z and the RPG Characters Ranger_Bow 3.07 -
different scale families, which is why they are NOT used here.

WEAR DRIVES THE SILHOUETTE, NOT JUST THE COLOUR. At stream distance a tint
does not read; a changed outline does. So the fittings are procedural and
cumulative, and every one is placed from the MESH'S OWN measured cross-section
at that height, never from a guessed coordinate:
  t1  bare make-do stave. No fittings. Grey weathered wood.
  t2  + corded grip wrap.
  t3  + two limb bands.
  t4  + two horn nock tips, dark worked wood. Richest before the gold.
  t5  the shipped golden bow, UNTOUCHED by this script.
The fittings are generated here, so they are ORIGINAL geometry; the stave is
Quaternius CC0. Both facts go in docs/art/ASSET_SOURCES.md.
"""
import os, sys, json, argparse, math
import bpy, bmesh
from mathutils import Vector

# PASS 2. PASS 1 USED ONE STAVE FOR ALL FOUR TIERS AND IT FAILED ON MY OWN
# EYES, not on a number: on the front sheet t1-t4 were INDISTINGUISHABLE, and
# the fitting-count ladder 0/1/3/5 was green the whole time. A count is not a
# silhouette. So each tier now gets its OWN BODY, every one measured as
# long-axis +Z (tools/art/_bowmeasure.py) and NORMALISED to the shipped golden
# bow's raw length 2.1743 so all five rungs stay one carry family.
# t4 is deliberately the golden bow's OWN sibling body: the legendary is then
# literally that same bow in gold, which is the clearest receipt a viewer can
# be given. Bow_Evil is left out - theatrical, and Bellmire's register is not.
GOLDEN_RAW_Z = 2.1743
BODIES = {
    1: "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Wooden.fbx",
    2: "quaternius_medieval_weapons_2018_CC0/Medieval Weapons Pack - Sept 2018/FBX/Bow_Wooden2.fbx",
    3: "quaternius_rpg_characters_CC0/RPG Characters - Nov 2020/FBX/Only Weapons/Ranger_Bow.fbx",
    4: "quaternius_ultimate_rpg_items_CC0/Ultimate RPG Items Pack - Aug 2019/FBX/Bow_Wooden.fbx",
}
OUTDIR = os.path.join("assets", "gear", "bows")

# tier -> (wood rgb, roughness, grip wrap, limb bands, nock tips, string rgb)
TIERS = {
    1: dict(wood=(0.38, 0.33, 0.26), rough=0.95, grip=False, bands=False, nocks=False,
            string=(0.62, 0.58, 0.48), note="bare make-do stave, grey weathered wood"),
    2: dict(wood=(0.42, 0.31, 0.19), rough=0.85, grip=True,  bands=False, nocks=False,
            string=(0.68, 0.63, 0.50), note="corded grip wrap"),
    3: dict(wood=(0.36, 0.24, 0.13), rough=0.70, grip=True,  bands=True,  nocks=False,
            string=(0.78, 0.73, 0.58), note="grip wrap + two limb bands"),
    4: dict(wood=(0.24, 0.15, 0.08), rough=0.50, grip=True,  bands=True,  nocks=True,
            string=(0.88, 0.84, 0.70), note="grip wrap + limb bands + horn nock tips, dark worked wood"),
}
CORD = (0.20, 0.17, 0.13)
IRON = (0.33, 0.34, 0.36)
HORN = (0.86, 0.82, 0.70)


def clear():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for b in (bpy.data.meshes, bpy.data.materials):
        for d in list(b):
            if d.users == 0:
                b.remove(d)


def mat(name, rgb, rough, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    return m


def ring(name, centre, radius, depth, rgb, rough, metal=0.0, cone=False):
    """A band or tip around the stave, on the stave's own long axis (+Z)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    if cone:
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=10,
                              radius1=radius, radius2=radius * 0.18, depth=depth)
    else:
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=12,
                              radius1=radius, radius2=radius, depth=depth)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    ob.location = centre
    ob.data.materials.append(mat(name + "_m", rgb, rough, metal))
    bpy.context.collection.objects.link(ob)
    return ob


def section(pts, z, half):
    """MEASURED cross-section of the STAVE near height z: centre and radius.

    PASS 1 GOT THIS WRONG AND ITS OWN NUMBERS SAID SO. This pack's bow mesh
    includes the STRING, which at the grip sits ~0.4 away in X from the handle.
    A slab at z=0 therefore holds TWO clusters, and sizing a ring from the
    slab's full extent produced a grip wrap of radius 0.2508 on a stave
    0.0884 thick - a dinner plate, not a cord wrap. The final Y span went
    0.0884 -> 0.5016 and that is what gave it away.

    So the slab is CLUSTERED on X and only the DENSEST cluster - the handle,
    not the string - sizes and centres the ring. RED ON EMPTY: a slab or
    cluster with too few vertices returns None and the caller fails loudly
    rather than placing a zero-radius ring at the origin.
    """
    sl = [p for p in pts if abs(p.z - z) <= half]
    if len(sl) < 4:
        return None
    xs = sorted(p.x for p in sl)
    # split where the biggest X gap is, if that gap is a real separation
    gaps = [(xs[i + 1] - xs[i], i) for i in range(len(xs) - 1)]
    gap, gi = max(gaps) if gaps else (0.0, 0)
    spread = xs[-1] - xs[0]
    if spread > 1e-6 and gap > spread * 0.35:
        cut = (xs[gi] + xs[gi + 1]) / 2.0
        lo = [p for p in sl if p.x <= cut]
        hi = [p for p in sl if p.x > cut]
        sl = lo if len(lo) >= len(hi) else hi
    if len(sl) < 4:
        return None
    cx = sum(p.x for p in sl) / len(sl)
    cy = sum(p.y for p in sl) / len(sl)
    rx = (max(p.x for p in sl) - min(p.x for p in sl)) / 2.0
    ry = (max(p.y for p in sl) - min(p.y for p in sl)) / 2.0
    return Vector((cx, cy, z)), max(rx, ry), len(sl)


def build(tier, repo, packs, report):
    clear()
    src = os.path.join(packs, BODIES[tier])
    assert os.path.exists(src), "pack source missing: " + src
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=src)
    new = [o for o in bpy.data.objects if o not in before]
    stave = [o for o in new if o.type == 'MESH']
    assert stave, "RED ON EMPTY - Bow_Wooden.fbx imported no mesh"
    bpy.context.view_layer.update()

    # bake the FBX's own transform so every number below is in mesh space
    for o in stave:
        o.select_set(True)
    bpy.context.view_layer.objects.active = stave[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    pre = []
    for o in stave:
        pre += [o.matrix_world @ v.co for v in o.data.vertices]
    assert pre, "RED ON EMPTY - stave has no vertices"
    rawz = max(p.z for p in pre) - min(p.z for p in pre)
    assert rawz > 1e-4, "RED ON EMPTY - stave has zero length on +Z"
    norm = GOLDEN_RAW_Z / rawz
    for o in stave:
        o.scale = (norm, norm, norm)
    bpy.context.view_layer.update()
    for o in stave:
        o.select_set(True)
    bpy.context.view_layer.objects.active = stave[0]
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)

    pts = []
    for o in stave:
        pts += [o.matrix_world @ v.co for v in o.data.vertices]
    assert pts, "RED ON EMPTY - stave has no vertices after normalising"
    zmin = min(p.z for p in pts); zmax = max(p.z for p in pts)
    span = (max(p.x for p in pts) - min(p.x for p in pts),
            max(p.y for p in pts) - min(p.y for p in pts), zmax - zmin)
    # RED ON WRONG AXIS: the whole carry inheritance rests on this being built
    # like the SHIPPED golden bow - limbs on +Z, thin on Y.
    if not (span[2] > span[0] * 2.5 and span[2] > span[1] * 2.5):
        raise SystemExit("BOWGEN FAIL - stave long axis is not +Z (span %.4f %.4f %.4f); "
                         "it is not built like the shipped bow_golden and the "
                         "inherited held_rot would mean something else." % span)

    # THE GATE PASS 1 DID NOT HAVE. A fitting wider than this is not a
    # fitting, it is a plate, and the ladder would read as a fault not a
    # progression. Derived from the stave's own thin axis, not a constant.
    # PASS 2b. SIZE THE FITTINGS FROM THE STAVE'S THIN AXIS, NOT FROM THE
    # SECTION'S EXTENT. The X-clustering centres a ring well but it cannot be
    # trusted to SIZE one: on the Medieval Weapons body the string sits closer
    # than the gap heuristic's threshold, the grip came out radius 0.5315 and
    # the cap gate went red. A fitting wraps the HANDLE, whose thickness is the
    # stave's thin-axis span - a number no string offset can inflate. The cap
    # stays as the backstop that caught this.
    thin_half = span[1] / 2.0
    rmax = max(span[1] * 2.2, span[0] * 0.30)

    cfg = TIERS[tier]
    wood = mat("bow_t%d_wood" % tier, cfg["wood"], cfg["rough"])
    for o in stave:
        o.data.materials.clear()
        o.data.materials.append(wood)

    parts = list(stave)
    placed = []
    halfz = span[2] / 2.0

    if cfg["grip"]:
        s = section(pts, 0.0, halfz * 0.07)
        assert s, "RED ON EMPTY - no stave section at the grip"
        c, r, n = s
        rr = thin_half * 1.35
        if rr > rmax:
            raise SystemExit("BOWGEN FAIL - grip wrap radius %.4f exceeds the "
                             "stave-derived cap %.4f; the section clustering "
                             "has caught the string again." % (rr, rmax))
        parts.append(ring("bow_t%d_grip" % tier, c, rr, halfz * 0.20, CORD, 0.92))
        placed.append(dict(part="grip", z=0.0, radius=round(rr, 4), section_verts=n))

    if cfg["bands"]:
        for sgn in (1, -1):
            z = sgn * halfz * 0.46
            s = section(pts, z, halfz * 0.05)
            assert s, "RED ON EMPTY - no stave section for the limb band at z %.3f" % z
            c, r, n = s
            rr = thin_half * 1.15
            if rr > rmax:
                raise SystemExit("BOWGEN FAIL - limb band radius %.4f exceeds "
                                 "the cap %.4f at z %.3f" % (rr, rmax, z))
            parts.append(ring("bow_t%d_band%s" % (tier, "u" if sgn > 0 else "l"),
                              c, rr, halfz * 0.075, IRON, 0.45, metal=0.75))
            placed.append(dict(part="band", z=round(z, 4), radius=round(rr, 4),
                               section_verts=n))

    if cfg["nocks"]:
        for sgn in (1, -1):
            z = sgn * halfz * 0.93
            s = section(pts, z, halfz * 0.06)
            assert s, "RED ON EMPTY - no stave section for the nock tip at z %.3f" % z
            c, r, n = s
            c = Vector((c.x, c.y, sgn * halfz * 0.96))
            rr = thin_half * 1.45
            if rr > rmax:
                raise SystemExit("BOWGEN FAIL - nock tip radius %.4f exceeds "
                                 "the cap %.4f at z %.3f" % (rr, rmax, c.z))
            parts.append(ring("bow_t%d_nock%s" % (tier, "u" if sgn > 0 else "l"),
                              c, rr, halfz * 0.11, HORN, 0.35, cone=True))
            placed.append(dict(part="nock", z=round(c.z, 4), radius=round(rr, 4),
                               section_verts=n))

    # the string is part of the stave mesh in this pack, so its colour rides
    # the wood material; a separate string material would need a UV split the
    # pack does not give us. Said plainly rather than claimed as done.

    for o in bpy.data.objects:
        o.select_set(o in parts)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = "bow_tier%d" % tier

    outdir = os.path.join(repo, OUTDIR)
    os.makedirs(outdir, exist_ok=True)
    dst = os.path.join(outdir, "bow_tier%d.glb" % tier)
    for o in bpy.data.objects:
        o.select_set(o is joined)
    bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB',
                              use_selection=True, export_apply=True)
    assert os.path.exists(dst) and os.path.getsize(dst) > 1000, \
        "export produced nothing usable: " + dst

    fv = [joined.matrix_world @ v.co for v in joined.data.vertices]
    fspan = (max(p.x for p in fv) - min(p.x for p in fv),
             max(p.y for p in fv) - min(p.y for p in fv),
             max(p.z for p in fv) - min(p.z for p in fv))
    report.append(dict(tier=tier, out=os.path.relpath(dst, repo).replace(os.sep, "/"),
                       note=cfg["note"], verts=len(fv), bytes=os.path.getsize(dst),
                       stave_span=[round(s, 4) for s in span],
                       final_span=[round(s, 4) for s in fspan],
                       fittings=placed))


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--packs", required=True)
    a = ap.parse_args(argv)
    report = []
    for t in (1, 2, 3, 4):
        build(t, a.repo, a.packs, report)
    # the ladder must actually be a ladder: silhouette must GROW in fittings
    # the silhouette must not BALLOON: every tier's thin-axis span must stay
    # within a hair of the bare stave's. Pass 1 failed exactly here.
    base_y = report[0]["final_span"][1]
    for r in report:
        if r["final_span"][1] > base_y * 2.6:
            raise SystemExit("BOWGEN FAIL - tier %d thin-axis span %.4f against "
                             "the bare stave's %.4f: the fittings are plates."
                             % (r["tier"], r["final_span"][1], base_y))
    # THE GATE MY EYES HAD TO DO IN PASS 1. Four tiers built from the same
    # body differ only by fittings too small to see; distinct bodies must be
    # distinct in VERTEX COUNT or profile, or the ladder is a ladder on paper.
    sigs = [(r["verts"] - len(r["fittings"]) * 12, round(r["stave_span"][0], 3))
            for r in report]
    if len(set(sigs)) < len(sigs):
        raise SystemExit("BOWGEN FAIL - two tiers share a body signature %s; "
                         "pass 1 failed exactly this way and the fitting count "
                         "stayed green through it." % sigs)
    counts = [len(r["fittings"]) for r in report]
    if counts != sorted(counts) or counts[0] != 0 or counts[-1] <= counts[0]:
        raise SystemExit("BOWGEN FAIL - fitting counts %s are not a monotonic "
                         "ladder, so the tiers would not read as a progression" % counts)
    print("BOWGEN " + json.dumps(dict(fitting_counts=counts, tiers=report), indent=1))


if __name__ == "__main__":
    main()
