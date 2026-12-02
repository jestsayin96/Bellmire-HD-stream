"""_bowcarry - RENDER THE BOW TIER LADDER ON A POSED HERO, WITH ITS TWO CONTROLS.

  blender -b -noaudio -P tools/art/_bowcarry.py -- --repo <repo> --gear <gear.gd dump>

`--gear` is a dump of `origin/main:scripts/gear.gd`, NOT this worktree's copy:
branch `art` is behind main and the carry must be read off the engine the game
actually ships. gearcarry.carry() walks the real held_rot/hand_scale branches
in source order and reports what the engine would do with each path TODAY.

THE TWO CONTROLS ARE THE POINT, not decoration:
  bow_A_withString.gltf  - what the game hands out at tiers 1, 2, 3 AND 4.
  artifact/bow_golden.glb - tier 5, and the SIBLING of the new stave: measured
                            identical in span and min/max to the same pack's
                            Bow_Golden.fbx, so the new bodies inherit a carry
                            already proven on a shipped piece.
Mr. E's acceptance question is not "is this a nice bow". It is the receipt
rule: can a viewer SEE that the tier he paid for is not the tier below. Six
bodies through ONE rig, ONE hero, ONE pose and ONE set of cameras is the only
honest way to answer it.

TWO CARRIES PER BODY, AND THE FIRST ONE IS EXPECTED TO LOOK WRONG:
  engine_today  - what gear.gd gives this exact path RIGHT NOW with no wiring
                  from any lane. For the new paths that is held_rot ZERO and
                  hand_scale 1.0, because assets/gear/bows/ matches no branch.
                  It is rendered so the WIRING THE GAME BUILD MUST DO is a
                  picture and not a sentence.
  inherited     - the golden bow's own carry, (0,0,90) at 0.60, via the
                  calibrated "staff" basis whose calibration record IS
                  (0,0,90). This is what the ladder should look like once wired.

WHAT GATES HARD, because these catch what the eye cannot:
  blank (no opaque pixels), border (figure cut by the frame), blind (the bow
  present but contributing ZERO moved pixels - measured the VIEWER'S way, with
  and without through one camera, renderer doing the depth), ground (vertices
  under the floor), and RED ON EMPTY (any metric taken over zero vertices is a
  FAIL, never a green).
AND THE QUESTION I OWE EVERY GATE: what does a PASS look like if the subject is
absent? A missing bow renders identically to a hidden one, so `moved == 0` is
the arm that catches it, and `--redproof` hides every bow and REQUIRES the gate
to go red. A gate that cannot go red is not a gate.
"""
import os, sys, json, argparse
import bpy
import numpy as np
from mathutils import Vector, Matrix, bvhtree

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import lordgen as G          # noqa: E402
import minibossfit as MF     # noqa: E402
import weaponfit as WF       # noqa: E402
import gearcarry as GC       # noqa: E402

OUTROOT = os.path.join("renders", "art", "bows")
MODELS = [
    ("control_t1_t4_shipped", "assets/gear/bow_A_withString.gltf"),
    ("tier1",                 "assets/gear/bows/bow_tier1.glb"),
    ("tier2",                 "assets/gear/bows/bow_tier2.glb"),
    ("tier3",                 "assets/gear/bows/bow_tier3.glb"),
    ("tier4",                 "assets/gear/bows/bow_tier4.glb"),
    ("control_t5_golden",     "assets/gear/artifact/bow_golden.glb"),
]
INHERIT_ROT = ("0", "0", "90")
INHERIT_SCALE = 0.60


def setup_scene():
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
    # the border check only means anything when the pixels it reasons about are
    # the pixels rendered - the omission the wand pass made, kept unrepeatable.
    if (scene.render.resolution_x, scene.render.resolution_y) != (WF.CELL_X, WF.CELL_Y) \
       or scene.render.resolution_percentage != 100:
        raise SystemExit("BOWCARRY FAIL - resolution %sx%s @%s%% but "
                         "WF.frame_outside derives the frame from FRAME_H and "
                         "the %sx%s aspect; the border check would be blind."
                         % (scene.render.resolution_x, scene.render.resolution_y,
                            scene.render.resolution_percentage, WF.CELL_X, WF.CELL_Y))
    return scene


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--gear", required=True)
    ap.add_argument("--full", action="store_true",
                    help="also render the engine's CURRENT unwired carry")
    ap.add_argument("--redproof", action="store_true",
                    help="hide every bow and REQUIRE the blind gate to go red")
    a = ap.parse_args(argv)

    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    roots, body, hinfo = MF.import_hero(a.repo)
    rig = next((o for o in roots if o.type == 'ARMATURE'), None)
    assert rig is not None and hinfo["posed"], "hero missing or in rest pose"
    bpy.context.view_layer.update()
    scene = setup_scene()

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
    cz = (WF.FRAME_H / 2.0) - WF.GROUND_UP

    out = []
    gate_red = False
    for label, model in MODELS:
        path = os.path.join(a.repo, model)
        if not os.path.exists(path):
            out.append(dict(label=label, model=model, ERROR="MISSING ON DISK"))
            continue
        res = "res://" + model.replace(os.sep, "/")
        eng = GC.carry(a.gear, res)

        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=path)
        new = [o for o in bpy.data.objects if o not in before]
        mesh = [o for o in new if o.type == 'MESH']
        root = [o for o in new if o.parent is None]
        assert mesh, "the model imported no mesh: " + model
        bpy.context.view_layer.update()

        rv = WF.world_verts(mesh)
        assert rv, "RED ON EMPTY - %s imported no vertices" % model
        sx = max(p.x for p in rv) - min(p.x for p in rv)
        sy = max(p.y for p in rv) - min(p.y for p in rv)
        sz = max(p.z for p in rv) - min(p.z for p in rv)
        long_axis = "XYZ"[[sx, sy, sz].index(max(sx, sy, sz))]
        raw_len = max(sx, sy, sz)

        # PASS 2 MEASURES SIZE AND ROLL SEPARATELY, EVEN THOUGH THEY SHARE ONE
        # RENDER PASS. Pass 1 showed two faults at once on the side view - the
        # bow read as an edge-on lath AND it was small - and a single combined
        # change would have left me unable to say which one helped. So:
        #   inherited_golden  the golden bow's own carry, 0.60. The pass-1 row.
        #   size_080          SAME rotation, larger only. Isolates SIZE.
        #   roll35_080        same size, plus 35 deg of roll about the slot's
        #                     own forward axis. Isolates ROLL. 35 is not a
        #                     guess: it is the angle S95 already proved on the
        #                     crossbow, whose prod had the identical edge-on
        #                     lath fault from every camera.
        carries = []
        if a.full:
            carries.append(("engine_today",
                            [float(v) for v in eng["held_rot_deg"]], eng["hand_scale"]))
        carries += [("inherited_golden", [0.0, 0.0, 90.0], INHERIT_SCALE),
                    ("size_080",         [0.0, 0.0, 90.0], 0.80),
                    ("roll35_080",       [0.0, 35.0, 90.0], 0.80)]

        for name, hr, hs in carries:
            if list(hr) == [0.0, 0.0, 0.0]:
                R, roll = Matrix.Identity(4), 0.0
            else:
                R, roll = WF.slot_matrix("staff", tuple(str(int(v)) for v in hr))
            S = Matrix.Diagonal((hs,) * 3).to_4x4()
            for o in root:
                o.matrix_world = base @ R @ S
            bpy.context.view_layer.update()

            wv = WF.world_verts(mesh)
            assert wv, "RED ON EMPTY - zero model vertices in world space"
            far = [p for p in wv if (p - slot).length > WF.FIST_R]
            if not far:
                out.append(dict(label=label, carry=name,
                                ERROR="every vertex inside the fist sphere - "
                                      "the clip test would be over nothing"))
                continue
            clip = sum(1 for p in far if WF.inside(trees, p))
            ground = sum(1 for p in wv if p.z < -0.002)
            zs = [p.z for p in wv]
            allpts = bpts + wv

            outdir = os.path.join(a.repo, OUTROOT, label, name)
            os.makedirs(outdir, exist_ok=True)
            rows, blanks, framed, blind = {}, [], [], []
            for vname, az in WF.VIEWS:
                cam = WF.make_cam(az, cz, allpts)
                WF.show(mesh, False)
                without = WF.render_to(os.path.join(outdir, "_no_%s.png" % vname))
                WF.show(mesh, not a.redproof)
                with_ = WF.render_to(os.path.join(outdir, "%s.png" % vname))
                moved = int(np.count_nonzero(
                    np.abs(with_ - without).max(axis=2) > 0.01))
                opaque = int(np.count_nonzero(with_[:, :, 3] > 0.5))
                if opaque == 0:
                    blanks.append(vname)
                fo_self = WF.frame_outside(cam, wv)
                fo_all = WF.frame_outside(cam, allpts)
                if moved == 0 or fo_self >= len(wv):
                    blind.append(vname)
                if fo_all:
                    framed.append([vname, int(fo_all)])
                rows[vname] = dict(moved=moved, opaque=opaque,
                                   model_verts_outside_frame=int(fo_self),
                                   frame_outside=int(fo_all))
                bpy.data.objects.remove(cam, do_unlink=True)
            WF.show(mesh, True)

            if blind:
                gate_red = True
            hard_ok = (not blanks) and (not blind) and (not framed) and ground == 0
            out.append(dict(
                label=label, model=model, carry=name,
                held_rot=hr, hand_scale=hs, roll_applied=round(roll, 2),
                raw_long_axis=long_axis, raw_len=round(raw_len, 4),
                length_in_hand=round(raw_len * hs, 3),
                reach_above_fist=round(max(zs) - slot.z, 3),
                tip_z=round(max(zs), 3),
                verts=len(wv), checked=len(far),
                clip=int(clip), clip_pct=round(100.0 * clip / len(far), 1),
                ground=int(ground), hard_gates_ok=hard_ok,
                blanks=blanks, blind_views=blind, frame_clipped=framed,
                views=rows, outdir=os.path.relpath(outdir, a.repo)))

        for o in new:
            try:
                bpy.data.objects.remove(o, do_unlink=True)
            except Exception:
                pass

    rep = dict(hero_h=round(hinfo["h"], 3),
               handslot=[round(v, 4) for v in slot],
               redproof=bool(a.redproof), gate_went_red=gate_red,
               control_note="clip is judged against the shipped controls in "
                            "this same report, not against zero: a held shaft "
                            "grazing the forearm is normal in this game",
               rows=out)
    if a.redproof and not gate_red:
        rep["REDPROOF_FAILED"] = ("every bow was hidden and the blind gate "
                                  "still passed - the gate cannot see its "
                                  "subject and is not a gate")
    d = os.path.join(a.repo, OUTROOT)
    os.makedirs(d, exist_ok=True)
    nm = "_carry_report_redproof.json" if a.redproof else "_carry_report.json"
    with open(os.path.join(d, nm), "w") as f:
        json.dump(rep, f, indent=1)
    print("BOWCARRY " + json.dumps(rep))


if __name__ == "__main__":
    main()
