"""_staffversus - THE TIER-5 STAFF THE VIEWER GETS TODAY, BESIDE THE ONE WE SHIPPED,
THROUGH ONE CAMERA.

  blender -b -noaudio -P tools/art/_staffversus.py -- --repo <repo> --gear <gear.gd dump>
                                                      [--redproof]

WHY THIS EXISTS. The 29 Nov delivery of `staff_golden.glb` carried one claim that
was ARGUED AND NOT PICTURED: that the golden staff is plainly not second-hand
beside the thing it replaces. The team lead said so and was right. The subject it
replaces is an ENEMY'S weapon - `gear.gd` KINDS["staff"].kit[4] and
KINDS["quarterstaff"].kit[4] are both `SKA + "Skeleton_Staff.gltf"`, the skeleton
character pack - so a viewer who spends months of points on a tier-5 staff is
handed a skeleton's stick. That is the receipt Mr. E's wear rule is about, and a
sentence cannot settle it. A picture can.

THREE PANELS, AND THE ORDER IS THE ARGUMENT:
  today                    Skeleton_Staff.gltf at THE CARRY THE ENGINE GIVES IT
                           TODAY, read off origin/main by gearcarry, no wiring
                           from any lane. This is what tier 5 buys right now.
  golden_engine_fallback   staff_golden.glb at the carry the engine would give
                           IT today if the game build only swapped the kit path
                           and changed nothing else.
  golden_up_roll00         staff_golden.glb at the carry the 29 Nov delivery
                           recommends, which needs a held_rot row in gear.gd.
                           THE GAME BUILD'S CHANGE, not mine.

ONE CAMERA. The camera for a view is built ONCE, from the UNION of the body's
points and EVERY panel's world verts, and the body-only render shares it. If the
camera moved between panels the sheet would be comparing cameras.

WHAT A PASS LOOKS LIKE IF THE SUBJECT IS ABSENT - asked, and answered by running
it. A panel whose weapon failed to import, or imported empty, or landed behind
the hero, would still be a clean picture of a hero and would pass "has opaque
pixels". So every panel is gated the VIEWER'S way: rendered with and without
through the one camera, and the pixels that MOVED are counted, letting the
renderer do the depth. moved == 0 is RED. `--redproof` hides staff_golden and
asserts BOTH golden panels go red on all three views while `today` stays green -
run it, do not trust that it would.

AND THE BOW FAULT, MADE UNREPEATABLE HERE. On 29 Nov the bow ladder's blind gate
passed FOUR IDENTICAL BOWS because a few edge pixels moved. A moved count says
something is there; it says NOTHING about whether the viewer could tell two
things apart. So this file also measures the SILHOUETTE: the moved-pixel mask of
each panel against each other panel's, as intersection-over-union. Two panels at
IoU >= 0.90 are the same picture to a viewer and that is RED, whatever the counts
say. A COUNT IS NOT A SILHOUETTE.

clip is REPORTED, not gated: `_wandscale.py` measured the controls and the
SHIPPED staff_rare clips 22.7% of its checked verts at its own engine carry,
staff_B 5.8%. A held shaft grazing the forearm is normal in this game. ground
(verts through the floor) and border (the figure cut by the frame) still gate.
"""
import os
import sys
import json
import argparse

import bpy
import numpy as np
from mathutils import Vector, Matrix, bvhtree

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import lordgen as G          # noqa: E402
import minibossfit as MF     # noqa: E402
import weaponfit as WF       # noqa: E402
import gearcarry as GC       # noqa: E402

GOLD_FILE = os.path.join("assets", "gear", "artifact", "staff_golden.glb")
GOLD_RES = "res://assets/gear/artifact/staff_golden.glb"
SKEL_FILE = os.path.join("addons", "kaykit_character_pack_skeletons",
                         "Assets", "gltf", "Skeleton_Staff.gltf")
SKEL_RES = ("res://addons/kaykit_character_pack_skeletons/Assets/gltf/"
            "Skeleton_Staff.gltf")
OUTROOT = os.path.join("renders", "art", "staff", "versus")
IOU_SAME = 0.90
BG = 0.45


def import_one(repo, relpath):
    """Import one model; return (root objects, mesh objects). Red on empty."""
    before = set(bpy.data.objects)
    path = os.path.join(repo, relpath)
    if not os.path.exists(path):
        raise SystemExit("STAFFVERSUS FAIL - %s is not on disk. The panel for "
                         "it would be a clean picture of a hero and would pass "
                         "any check that only asks for opaque pixels." % relpath)
    ext = os.path.splitext(path)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    else:
        raise SystemExit("STAFFVERSUS FAIL - unknown extension %r" % ext)
    new = [o for o in bpy.data.objects if o not in before]
    mesh = [o for o in new if o.type == 'MESH']
    root = [o for o in new if o.parent is None]
    if not mesh:
        raise SystemExit("STAFFVERSUS FAIL - %s imported NO MESH." % relpath)
    bpy.context.view_layer.update()
    return root, mesh


def place(root, base, held_rot, hand_scale):
    """Put a model in the hand exactly as the engine's two accessors describe."""
    if [float(v) for v in held_rot] == [0.0, 0.0, 0.0]:
        R, roll = Matrix.Identity(4), 0.0
    else:
        R, roll = WF.slot_matrix("staff", (str(held_rot[0]), str(held_rot[1]),
                                           str(held_rot[2])))
    S = Matrix.Diagonal((hand_scale,) * 3).to_4x4()
    for o in root:
        o.matrix_world = base @ R @ S
    bpy.context.view_layer.update()
    return roll


def span(verts):
    return [round(max(p[i] for p in verts) - min(p[i] for p in verts), 3)
            for i in range(3)]


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--gear", required=True,
                    help="a dump of origin/main:scripts/gear.gd, NOT this "
                         "worktree's copy - branch art runs behind main and the "
                         "carry must be read off the engine that ships")
    ap.add_argument("--redproof", action="store_true",
                    help="hide staff_golden entirely and assert both golden "
                         "panels go RED on every view")
    a = ap.parse_args(argv)

    gold_carry = GC.carry(a.gear, GOLD_RES)
    skel_carry = GC.carry(a.gear, SKEL_RES)

    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    roots, body, hinfo = MF.import_hero(a.repo)
    rig = next((o for o in roots if o.type == 'ARMATURE'), None)
    assert rig is not None and hinfo["posed"], "hero missing or in rest pose"
    bpy.context.view_layer.update()

    scene = bpy.context.scene
    G.set_engine(scene)
    scene.render.resolution_x, scene.render.resolution_y = WF.CELL_X, WF.CELL_Y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    for nm, rot, en in (("key", (-0.95, 0.0, 0.7), 3.2),
                        ("fill", (-1.2, 0.0, -2.1), 1.3)):
        if nm not in bpy.data.objects:
            ld = bpy.data.lights.new(nm, 'SUN')
            ld.energy = en
            lo = bpy.data.objects.new(nm, ld)
            lo.rotation_euler = rot
            bpy.context.collection.objects.link(lo)
    if (scene.render.resolution_x, scene.render.resolution_y) != (WF.CELL_X, WF.CELL_Y) \
       or scene.render.resolution_percentage != 100:
        raise SystemExit("STAFFVERSUS FAIL - resolution %sx%s @%s%% but "
                         "WF.frame_outside derives the frame from FRAME_H and "
                         "the %sx%s aspect; the border check would be blind."
                         % (scene.render.resolution_x, scene.render.resolution_y,
                            scene.render.resolution_percentage,
                            WF.CELL_X, WF.CELL_Y))

    pb = rig.pose.bones["handslot.r"]
    base = rig.matrix_world @ pb.matrix
    slot = base @ Vector((0, 0, 0))

    dg = bpy.context.evaluated_depsgraph_get()
    trees = []
    for ob in body:
        try:
            trees.append(bvhtree.BVHTree.FromObject(ob, dg))
        except Exception:
            pass
    assert trees, "no BVH from the body - every clip count would be over nothing"
    bmn, bmx, bpts = G.world_bounds(body)

    gold_root, gold_mesh = import_one(a.repo, GOLD_FILE)
    skel_root, skel_mesh = import_one(a.repo, SKEL_FILE)
    models = {"gold": (gold_root, gold_mesh), "skel": (skel_root, skel_mesh)}
    all_weapon_mesh = gold_mesh + skel_mesh

    # The span of each model AT THE IDENTITY CARRY, IN WORLD SPACE - not the
    # raw import. The distinction matters and the first draft of this file got
    # the label wrong: `_staffcarry.py` measures the span straight off the
    # import, in the model's own axes, and asserts the golden shaft comes back
    # on +Z. It does. What is reported here is what the HAND does to it, and
    # both staves come out long on world X - lying FORWARD - which is precisely
    # the finding, not a contradiction of that assertion. The staff basis
    # sends mesh +Z to slot -X (up), so a model built on another axis means
    # something different by the same held_rot. REPORTED for both rather than
    # asserted on the subject under comparison: the point of `today` is to show
    # what the engine does with the enemy's stick, warts and axis and all.
    raw = {}
    for key, (root, mesh) in models.items():
        place(root, base, [0, 0, 0], 1.0)
        rv = WF.world_verts(mesh)
        if not rv:
            raise SystemExit("STAFFVERSUS FAIL - RED ON EMPTY: %s has no "
                             "vertices in world space." % key)
        s = span(rv)
        raw[key] = dict(span_xyz=s, verts=len(rv),
                        long_axis_world="xyz"[s.index(max(s))],
                        note="world-space span at held_rot (0,0,0) scale 1.0, "
                             "NOT the model's own axes")

    PANELS = [
        ("today", "skel", [float(v) for v in skel_carry["held_rot_deg"]],
         skel_carry["hand_scale"],
         "Skeleton_Staff.gltf at the carry origin/main gives it TODAY - "
         "KINDS['staff'].kit[4] and KINDS['quarterstaff'].kit[4]"),
        ("golden_engine_fallback", "gold",
         [float(v) for v in gold_carry["held_rot_deg"]],
         gold_carry["hand_scale"],
         "staff_golden.glb at the carry origin/main would give it today with "
         "the kit path swapped and nothing else changed"),
        ("golden_up_roll00", "gold", [0.0, 0.0, 90.0], gold_carry["hand_scale"],
         "staff_golden.glb at the carry the 29 Nov delivery recommends - needs "
         "a held_rot row in gear.gd, which is the GAME BUILD's change"),
    ]

    # ---- pass A: place every panel once, to build the shared point set ----
    geo, campts = {}, list(bpts)
    for name, key, hr, hs, _why in PANELS:
        root, mesh = models[key]
        roll = place(root, base, hr, hs)
        wv = WF.world_verts(mesh)
        if not wv:
            raise SystemExit("STAFFVERSUS FAIL - RED ON EMPTY: panel %s has "
                             "zero weapon vertices." % name)
        far = [p for p in wv if (p - slot).length > WF.FIST_R]
        if not far:
            raise SystemExit("STAFFVERSUS FAIL - RED ON EMPTY: every vertex of "
                             "panel %s is inside the fist sphere, so its clip "
                             "count would be taken over nothing." % name)
        geo[name] = dict(
            held_rot=hr, hand_scale=hs, roll_applied=round(roll, 2),
            verts=len(wv), checked=len(far),
            clip=int(sum(1 for p in far if WF.inside(trees, p))),
            ground=int(sum(1 for p in wv if p.z < -0.002)),
            span_xyz=span(wv),
            length_in_hand=round(max(p.z for p in wv) - min(p.z for p in wv), 3),
            reach_above_fist=round(max(p.z for p in wv) - slot.z, 3),
            tip_z=round(max(p.z for p in wv), 3),
            _wv=wv)
        geo[name]["clip_pct"] = round(100.0 * geo[name]["clip"] / len(far), 1)
        campts.extend(wv)

    if a.redproof:
        WF.show(gold_mesh, False)

    # ---- pass B: one camera per view, shared by the body-only render and all panels ----
    # Mode gets its own directory. Running live and redproof CONCURRENTLY into
    # one directory had them reading each other's half-written PNGs - the
    # redproof died on a (0,0,4) array and the live report came back without
    # the block I had just added to it. Neither failure was in the thing under
    # test. Separate directories, and run them one after the other.
    outdir = os.path.join(a.repo, OUTROOT, "redproof" if a.redproof else "live")
    os.makedirs(outdir, exist_ok=True)
    tiles, rows, reds = {}, {}, []
    for vname, az in WF.VIEWS:
        cz = (WF.FRAME_H / 2.0) - WF.GROUND_UP
        cam = WF.make_cam(az, cz, campts)
        WF.show(all_weapon_mesh, False)
        without = WF.render_to(os.path.join(outdir, "_body_only_%s.png" % vname))
        masks = {}
        for name, key, hr, hs, _why in PANELS:
            root, mesh = models[key]
            place(root, base, hr, hs)
            WF.show(all_weapon_mesh, False)
            if not (a.redproof and key == "gold"):
                WF.show(mesh, True)
            img = WF.render_to(os.path.join(outdir, "%s_%s.png" % (name, vname)))
            tiles[(name, vname)] = img
            m = np.abs(img - without).max(axis=2) > 0.01
            masks[name] = m
            moved = int(np.count_nonzero(m))
            opaque = int(np.count_nonzero(img[:, :, 3] > 0.5))
            wv = geo[name]["_wv"]
            fo_self = int(WF.frame_outside(cam, wv))
            fo_all = int(WF.frame_outside(cam, bpts + wv))
            blind = (moved == 0) or (fo_self >= len(wv))
            row = dict(moved=moved, opaque=opaque,
                       weapon_verts_outside_frame=fo_self,
                       frame_outside_all=fo_all, blind=blind)
            rows.setdefault(name, {})[vname] = row
            if blind:
                reds.append("%s/%s BLIND (moved %d, verts outside frame %d of %d)"
                            % (name, vname, moved, fo_self, len(wv)))
            if opaque == 0:
                reds.append("%s/%s BLANK" % (name, vname))
            if fo_all:
                reds.append("%s/%s FRAME-CLIPPED (%d pts outside)"
                            % (name, vname, fo_all))
        # THE BOW FAULT: a moved count says a thing is there, never that a
        # viewer could tell two things apart.
        for i in range(len(PANELS)):
            for j in range(i + 1, len(PANELS)):
                na, nb = PANELS[i][0], PANELS[j][0]
                A, B = masks[na], masks[nb]
                union = int(np.count_nonzero(A | B))
                inter = int(np.count_nonzero(A & B))
                if union == 0:
                    reds.append("%s vs %s/%s IoU OVER ZERO PIXELS - red on empty"
                                % (na, nb, vname))
                    continue
                iou = inter / float(union)
                rows.setdefault("_iou", {}).setdefault(vname, {})[
                    "%s_vs_%s" % (na, nb)] = round(iou, 4)
                if iou >= IOU_SAME:
                    reds.append("%s vs %s/%s INDISTINGUISHABLE - silhouette IoU "
                                "%.4f >= %.2f" % (na, nb, vname, iou, IOU_SAME))
        bpy.data.objects.remove(cam, do_unlink=True)

    # ---- THE WEAR GATE, AND THE SHEET IS WHY IT EXISTS ----
    # Mr. E's rule 2: "A viewer who spent months of points on a legendary piece
    # must not get something second-hand. Condition is the RECEIPT for what
    # viewers paid for." Every gate above this one can pass a tier-5 artifact
    # that is SMALLER AND QUIETER ON SCREEN than the trash-mob stick it
    # replaces - blank, border, blind and IoU all say "present and different",
    # and "present and different" is not "worth the points". I looked at the
    # sheet and the enemy's skull staff is the loudest thing in it. So PRESENCE
    # is measured the same viewer's way as everything else here: moved pixels
    # through the one camera, artifact over incumbent, per view. Below 1.0 the
    # viewer's eye is being given LESS for the points, and that is RED.
    wear = {}
    for vname in [v for v, _ in WF.VIEWS]:
        inc = rows["today"][vname]["moved"]
        art = rows["golden_up_roll00"][vname]["moved"]
        if inc <= 0:
            reds.append("WEAR/%s RED ON EMPTY - the incumbent moved 0 px, so "
                        "the ratio would be taken over nothing" % vname)
            continue
        r = art / float(inc)
        wear[vname] = dict(incumbent_moved=inc, artifact_moved=art,
                           presence_ratio=round(r, 3))
        if r < 1.0 and not a.redproof:
            reds.append("WEAR/%s FAIL - the tier-5 artifact moves %d px where "
                        "the enemy stick it replaces moves %d: presence ratio "
                        "%.3f. The viewer is paying months of points for a "
                        "SMALLER object." % (vname, art, inc, r))

    # ---- the sheet: rows are views, columns are the three panels, left to right ----
    h, w, _ = next(iter(tiles.values())).shape
    GAP = 6
    names = [p[0] for p in PANELS]
    views = [v for v, _ in WF.VIEWS]
    H = len(views) * h + (len(views) + 1) * GAP
    W = len(names) * w + (len(names) + 1) * GAP
    sheet = np.full((H, W, 4), BG, dtype=np.float32)
    sheet[..., 3] = 1.0
    # THE FLIP, AND I FOUND IT BY LOOKING. Pass 1 of this file wrote the sheet
    # with every figure UPSIDE DOWN and scored GREEN on all of it: `WF.read_png`
    # returns Blender's own BOTTOM-UP row order, `Image.pixels` consumes that
    # same bottom-up order, and the `[::-1]` on save therefore inverted a sheet
    # that was already right. Not one gate here could see it - blank, border,
    # blind and IoU are every one of them orientation-blind, and the two
    # renders a mask is taken over are inverted together so the mask is correct
    # either way. `_staffsheet.py` has had the answer all along: flip each tile
    # ON LOAD so the sheet is built top-down, then flip once on save. ASK WHAT
    # YOUR HARNESS CANNOT SEE - this is what it cannot see.
    for i, vname in enumerate(views):
        for j, name in enumerate(names):
            t = tiles[(name, vname)][::-1]
            y, x = GAP + i * (h + GAP), GAP + j * (w + GAP)
            al = t[..., 3:4]
            sheet[y:y + h, x:x + w, :3] = t[..., :3] * al + BG * (1.0 - al)
    tag = "_redproof" if a.redproof else ""
    out = os.path.join(outdir, "_versus_sheet%s.png" % tag)
    im = bpy.data.images.new("sheet", W, H, alpha=True)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels = sheet[::-1].ravel().tolist()
    im.filepath_raw = out
    im.file_format = 'PNG'
    im.save()
    differing = int((sheet[..., :3].max(axis=2) > BG + 0.02).sum())
    if differing < 5000:
        raise SystemExit("STAFFVERSUS FAIL - the sheet is effectively blank "
                         "(%d px differ from the background)" % differing)

    for v in geo.values():
        v.pop("_wv", None)
    rep = dict(
        mode="redproof" if a.redproof else "live",
        subject=GOLD_FILE, replaces=SKEL_FILE,
        hero_h=round(hinfo["h"], 3),
        handslot=[round(x, 4) for x in slot],
        engine_carry_read_off_main=dict(staff_golden=gold_carry,
                                       Skeleton_Staff=skel_carry),
        at_identity_carry_world=raw,
        panels=[dict(name=n, why=why, **geo[n]) for n, _k, _hr, _hs, why in PANELS],
        views=rows,
        sheet=os.path.relpath(out, a.repo),
        sheet_px=[W, H], sheet_differing_px=differing,
        iou_same_threshold=IOU_SAME,
        wear=wear,
        reds=reds,
        clip_control_note="clip is REPORTED not gated: shipped staff_rare clips "
                          "22.7% of checked verts at its own engine carry, "
                          "staff_B 5.8% (_scale_sweep.json)",
        verdict="RED" if reds else "GREEN")
    with open(os.path.join(outdir, "_versus_report%s.json" % tag), "w") as f:
        json.dump(rep, f, indent=1)
    print("STAFFVERSUS " + json.dumps(rep))

    if a.redproof:
        want = [n for n in ("golden_engine_fallback", "golden_up_roll00")
                for v in views]
        missing = []
        for n in ("golden_engine_fallback", "golden_up_roll00"):
            for v in views:
                if not rows[n][v]["blind"]:
                    missing.append("%s/%s stayed GREEN with the golden staff "
                                   "hidden (moved %d)" % (n, v, rows[n][v]["moved"]))
        for v in views:
            if rows["today"][v]["blind"]:
                missing.append("today/%s went red too - the redproof hid more "
                               "than the subject" % v)
        if missing:
            raise SystemExit("STAFFVERSUS REDPROOF FAILED - the gate cannot see "
                             "the subject's absence: %s" % "; ".join(missing))
        print("STAFFVERSUS REDPROOF OK - all %d golden panels went blind-red "
              "with the mesh hidden, and all %d `today` panels stayed green."
              % (len(want), len(views)))


if __name__ == "__main__":
    main()
