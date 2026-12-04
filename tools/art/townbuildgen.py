"""townbuildgen - BUILD THE TIERS, PUT THEM ON THE GROUND BESIDE A BODY, LOOK.

  blender -b -noaudio -P tools/art/townbuildgen.py -- --repo <repo>

A BUILDING IS JUDGED THE SAME WAY AS GEAR, WITH THE GROUND AS ITS BODY. So:
every tier is rendered standing on a ground plane WITH THE MEASURED KayKit
Knight beside it, from front, side and back, and the three tiers go on ONE
side-by-side sheet through ONE camera at ONE ortho scale - because the row's
acceptance test is that the progression reads AT A GLANCE, and three sheets at
three scales cannot show that.

THE GATES, AND WHAT EACH ONE CANNOT SEE - stated so the next seat does not
trust them further than they go:
  1. BLANK      - opaque pixels > 0. Cannot see a clipped subject.
  2. BORDER     - zero alpha on the 1-px frame. Cannot see a subject that is
                  merely small.
  3. SUBJECT SEEN - render twice, once with the building hidden, and count the
                  pixels that MOVED. *** THIS IS THE ONE THAT CATCHES AN EMPTY
                  FRAME WITH A PASS ON IT. *** On 27 Nov my own side-on gate
                  passed a shot of the tier-5 spear with no spear in it; a
                  with/without difference cannot do that, because a missing
                  subject moves zero pixels. RED ON EMPTY: < 1500 px is RED.
  4. HERO SEEN  - the same difference for the body, separately. A sheet whose
                  scale reference failed to render is WORSE than no reference.
  5. TIER SPREAD - the three tiers' own pixel heights and widths, published.
                  *** THIS IS A NUMBER AND THE PROGRESSION IS A PICTURE. *** It
                  can say the silhouettes differ; it CANNOT say the viewer reads
                  tier 3 as richer than tier 1. Only looking says that, and the
                  summary says what I saw.
  6. LABEL      - every caption's own box carries ink. It CANNOT see captions
                  that overlap each other: the probe sheet earlier this run
                  scored every label > 3600 px and was unreadable in the middle.
                  Labels are therefore placed on separate rows BY CONSTRUCTION,
                  and that is a layout fix, not a gate.
"""
import argparse, json, math, os, sys

import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordgen as G
import lordlib as L
import townbuild as TB
import townlib as T          # ladder_gate - see its docstring

# *** --mod / --tag ADDED 28 Nov 18:4x CT FOR THE MARKET LADDER AND THE WELL'S
# OWN ARTEFACTS ARE UNTOUCHED BY DEFAULT. *** This file hardcoded `townbuild`
# and wrote `_report.json` + `_tiers_side_by_side.png` at the town root. Adding
# the market's four stages to TB.ORDER would have CLOBBERED the well ladder's
# shipped GREEN report with a different item's numbers - a destructive edit
# dressed as a feature. So the module and the output stem are arguments: no
# --mod means townbuild and no --tag means the exact same filenames as before.
TAG = ""

W5 = r"C:\hd adventure\bellmire-art"
HERO = os.path.join(W5, "addons", "kaykit_character_pack_adventures",
                    "Characters", "gltf", "Knight.glb")
VIEWS = (("front", 0.0, 10.0), ("three_quarter", 38.0, 14.0),
         ("side", 90.0, 10.0), ("back", 180.0, 10.0))


def build(key):
    """Merge by material slot: one draw call per slot, not one per stone."""
    tier = TB.CANON[key][1]
    pal = TB.PAL[tier]
    mats = {s: L.mat_solid("%s_%s" % (key, s), c,
                           0.30 if s == 'water' else (0.42 if s == 'iron' else 0.72),
                           0.55 if s == 'iron' else 0.02)
            for s, c in pal.items()}
    P = TB.BUILDERS[key]()
    groups = {}
    for verts, faces, slot in P.items:
        gv, gf = groups.setdefault(slot, ([], []))
        off = len(gv)
        gv.extend(verts)
        gf.extend([tuple(i + off for i in f) for f in faces])
    objs = []
    for slot, (gv, gf) in groups.items():
        objs.append(L.make("%s_%s" % (key, slot), gv, gf, mats[slot]))
    bpy.context.view_layer.update()
    return objs, P


def add_hero(dx):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=HERO)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    arm = next((o for o in new if o.type == 'ARMATURE'), None)
    if arm is not None and "Idle" in bpy.data.actions:
        if arm.animation_data is None:
            arm.animation_data_create()
        arm.animation_data.action = bpy.data.actions["Idle"]
        bpy.context.scene.frame_set(1)
    # *** THE 16 MESHES ARE NOT ONE BODY. *** Named off the file this run:
    # Knight_{Body,Head,Helmet,ArmLeft,ArmRight,LegLeft,LegRight,Cape} are the
    # figure; 1H_Sword, 1H_Sword_Offhand, 2H_Sword, Badge/Rectangle/Round/Spike
    # _Shield and an `Icosphere` spanning z -1.0..+1.0 are loose equipment
    # variants stacked in the same file. MY FIRST FILTER KEPT THEM: a sword and
    # a shield hung in the air at the right of the sheet, the camera had to
    # frame them, and the three wells came out at 15% of the frame width. The
    # `hero_moved_px` gate read 20-37k and PASSED - ON THE WRONG OBJECT. A
    # with/without difference proves something moved, never that it was the
    # thing you named. Whitelist by exact name, never by substring.
    BODY = {"Knight_Body", "Knight_Head", "Knight_Helmet", "Knight_ArmLeft",
            "Knight_ArmRight", "Knight_LegLeft", "Knight_LegRight", "Knight_Cape"}
    keep = []
    for o in meshes:
        base = o.name.split(".")[0]
        if base in BODY:
            keep.append(o)
        else:
            o.hide_render = True
    if not keep:
        keep = meshes
    # Move the ARMATURE only. The meshes are parented to it, so moving both
    # displaced every child twice - which is the other half of why the first
    # sheet was wrong.
    roots = [o for o in new if o.parent is None]
    for o in roots:
        o.location = (o.location.x + dx, o.location.y, o.location.z)
    bpy.context.view_layer.update()
    return keep, list(new)


def ground(radius, mat):
    v, f = L.box(radius * 2.6, radius * 2.6, 0.12)
    ob = L.make("ground", v, f, mat)
    ob.location = (0.0, 0.0, -0.06)
    return ob


def alpha_px(p):
    a = G.read_png(p)
    return int((a[..., 3] > 0.03).sum())


def moved_px(p1, p2):
    a, b = G.read_png(p1), G.read_png(p2)
    return int((np.abs(a - b).max(axis=2) > 0.02).sum())


def border_px(p):
    a = G.read_png(p)
    e = np.concatenate([a[0, :, 3], a[-1, :, 3], a[:, 0, 3], a[:, -1, 3]])
    return int((e > 0.03).sum())


def aim_cam(scene, cam, cam_d, pts, center, radius, az, el, resx, resy, pad=1.08):
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))).normalized()
    cam.location = center + d * (radius * 4.0 + 2.0)
    cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    mw = cam.matrix_world
    right = (mw.to_3x3() @ Vector((1, 0, 0))).normalized()
    up = (mw.to_3x3() @ Vector((0, 1, 0))).normalized()
    fwd = (mw.to_3x3() @ Vector((0, 0, -1))).normalized()
    wide = max(abs((p - center).dot(right)) for p in pts) * 2.0
    tall = max(abs((p - center).dot(up)) for p in pts) * 2.0
    cam_d.ortho_scale = max(wide, tall * (resx / float(resy))) * pad
    dep = [(p - cam.location).dot(fwd) for p in pts]
    # SCALE TRAP: clip from the MEASURED depth span, never from defaults
    cam_d.clip_start = max(0.01, min(dep) - radius * 0.5)
    cam_d.clip_end = max(dep) + radius * 2.0 + 5.0


def scene_setup(resx, resy):
    scene = bpy.context.scene
    eng = G.set_engine(scene)
    scene.render.resolution_x, scene.render.resolution_y = resx, resy
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = next((n for n in scene.world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs['Color'].default_value = (0.055, 0.06, 0.075, 1.0)
        bg.inputs['Strength'].default_value = 1.0
    return scene, eng



def _now_ct():
    """THE REPORT'S OWN STAMP, READ OFF THE CLOCK - NEVER TYPED.

    This file shipped a hardcoded `"28 Nov 2026 01:0x CT"` and every report
    written after it carried that stamp, including the 17:5x colourspace
    rebuild: a report that lies about when it was produced is the same fault
    class as a future stamp, and the house has already been bitten by stamps
    typed by hand. cruzader's local zone IS Central, so the fallback is correct
    on this machine; the ZoneInfo arm is there so it stays correct anywhere.
    """
    from datetime import datetime
    try:
        from zoneinfo import ZoneInfo
        n = datetime.now(ZoneInfo("America/Chicago"))
    except Exception:
        n = datetime.now()                      # cruzader is Central
    return n.strftime("%d %b %Y %H:%M CT")

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=W5)
    ap.add_argument("--resx", type=int, default=900)
    ap.add_argument("--resy", type=int, default=760)
    ap.add_argument("--mod", default="townbuild",
                    help="builders module: ORDER/BUILDERS/CANON/PAL (+GROWTH, SHEET_TITLE)")
    ap.add_argument("--tag", default="",
                    help="output stem: _report<tag>.json / _tiers_side_by_side<tag>.png")
    ap.add_argument("--rx", type=int, default=1680, help="SHEET width")
    ap.add_argument("--ry", type=int, default=760, help="SHEET height")
    # The sheet camera was hardcoded at az 24 / el 11, which suits a 7 m well
    # ladder seen from the kerb. Across 37 m of market it is nearly side-on:
    # rank after rank of awning edges, with the cobbles, the lanes, the
    # crier's step, the shopfronts and the caravan yard all hidden behind the
    # front row. A market is read from ABOVE, which is also how the stream
    # sees the town. Defaults unchanged, so the well's sheet is untouched.
    ap.add_argument("--sheet-az", type=float, default=24.0)
    ap.add_argument("--sheet-el", type=float, default=11.0)
    # *** AND THE OVERHEAD SHEET IS A SECOND PICTURE, NOT A NEW CAMERA FOR THE
    # GATED ONE - BECAUSE `ladder_gate` IS CALIBRATED AT el 11 AND I PROVED IT
    # BREAKS ABOVE THAT. *** Shooting the market ladder at el 38 made the gate
    # go RED twice, and BOTH were the instrument, not the art:
    #   SHEET TOO SMALL TO READ - the floor is `h_px / resy` against 0.16,
    #     derived in townlib from well and hall sheets shot near the kerb. At
    #     el 38 a tier's PIXEL height is height*cos(el) + depth*sin(el), so the
    #     shallow stage 1 (2.96 m deep) shrinks while nothing about the camera
    #     changed.
    #   TIERS NOT AT ONE SCALE - the check divides h_px by HEIGHT IN METRES and
    #     calls it px/m. At el 38 that quotient is dominated by DEPTH: stage 1
    #     read 65.7 and stage 3 143.4 off ONE ortho camera at ONE scale. A
    #     2.18x "spread" on a sheet that is provably one scale.
    # The right fix is to project the expected extent with the elevation, and
    # that is a change to a SHARED instrument three shipped ladders are gated
    # on; its floor was derived from known-good and known-bad samples shot at
    # el 11 and would have to be re-derived from samples re-shot. I am not
    # doing that at the end of an hour and I am not loosening a tolerance to
    # get green either. So the GATED sheet stays at the camera the gate was
    # calibrated for, and the overhead goes beside it, measured for blank,
    # border and subject-seen but NOT ladder-gated, and judged BY EYE - which
    # is what the row's acceptance test ("the progression reads at a glance")
    # has always actually been.
    ap.add_argument("--overhead-az", type=float, default=0.0)
    ap.add_argument("--overhead-el", type=float, default=0.0,
                    help="second, UNGATED sheet elevation; 0 = do not shoot one")
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    global TB, TAG
    if a.mod != "townbuild":
        import importlib
        TB = importlib.import_module(a.mod)
    TAG = ("_" + a.tag) if a.tag else ""
    root = os.path.join(a.repo, "renders", "art", "town")
    glbdir = os.path.join(a.repo, "assets", "buildings")
    os.makedirs(glbdir, exist_ok=True)
    report = {"when_ct": _now_ct(), "tiers": {}, "errors": []}

    # ---------------------------------------------------- per tier: glb + views
    for key in TB.ORDER:
        G.purge()
        scene, eng = scene_setup(a.resx, a.resy)
        objs, P = build(key)
        mn, mx, _ = G.world_bounds(objs)
        row = {"title": TB.CANON[key][0], "tier": TB.CANON[key][1],
               "n_parts": len(P.items),
               "n_vert": sum(len(o.data.vertices) for o in objs),
               "n_mesh_merged": len(objs),
               "dims": [round(v, 4) for v in (mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)],
               "base_dz_m": round(mn.z, 4),
               "centre_dx_dy": [round(((mn + mx) / 2).x, 4), round(((mn + mx) / 2).y, 4)]}
        gp = os.path.join(glbdir, "town_%s.glb" % key)
        G.export_glb(objs, gp)
        row["glb"] = os.path.relpath(gp, a.repo).replace("\\", "/")
        row["glb_bytes"] = os.path.getsize(gp) if os.path.isfile(gp) else 0

        hero_meshes, hero_all = add_hero(dx=mx.x + 0.55)
        gmat = L.mat_solid("gnd", (0.21, 0.20, 0.18), 0.95, 0.0)
        # *** GROUND OFF THE FOOTPRINT, NOT THE DIAGONAL. *** This was
        # `(mx - mn).length`, and `ground()` then multiplies by 2.6: for the
        # 2.5 m well that is a sane 11 m apron, but for the market's 14.7 x
        # 9.3 x 4.4 district it is a 46 m slab, the camera frames THE SLAB,
        # and the subject became a speck in the middle of an empty grey field
        # with the Knight too small to see - which is exactly how the first
        # market pass tripped HERO REFERENCE NOT SEEN on five views. Raising
        # the resolution made the gate pass and did NOT make the picture good;
        # the picture is what said so. Derived from the larger plan dimension.
        gnd = ground(max(2.0, max(mx.x - mn.x, mx.y - mn.y) * 0.42), gmat)
        bpy.context.view_layer.update()
        allm = objs + hero_meshes + [gnd]
        mn2, mx2, pts = G.world_bounds(allm)
        center = (mn2 + mx2) / 2.0
        radius = max(0.6, (mx2 - mn2).length / 2.0)
        G.add_lights(center, radius, (0.85, 0.88, 0.95))
        cam_d = bpy.data.cameras.new("cam"); cam_d.type = 'ORTHO'
        cam = bpy.data.objects.new("cam", cam_d)
        bpy.context.collection.objects.link(cam); scene.camera = cam
        outd = os.path.join(root, key); os.makedirs(outd, exist_ok=True)
        vrep = {}
        for vname, az, el in VIEWS:
            aim_cam(scene, cam, cam_d, pts, center, radius, az, el, a.resx, a.resy)
            p = os.path.join(outd, "%s.png" % vname)
            scene.render.filepath = p
            bpy.ops.render.render(write_still=True)
            op = alpha_px(p)
            bd = border_px(p)
            for o in objs:
                o.hide_render = True
            pn = os.path.join(outd, "_no_%s.png" % vname)
            scene.render.filepath = pn
            bpy.ops.render.render(write_still=True)
            mv = moved_px(p, pn)
            for o in objs:
                o.hide_render = False
            for o in hero_meshes:
                o.hide_render = True
            ph = os.path.join(outd, "_nohero_%s.png" % vname)
            scene.render.filepath = ph
            bpy.ops.render.render(write_still=True)
            hv = moved_px(p, ph)
            for o in hero_meshes:
                o.hide_render = False
            vrep[vname] = {"opaque_px": op, "border_alpha_px": bd,
                           "subject_moved_px": mv, "hero_moved_px": hv}
            if op == 0:
                report["errors"].append("%s/%s BLANK" % (key, vname))
            if bd > 0:
                report["errors"].append("%s/%s BORDER %d - clipped" % (key, vname, bd))
            if mv < 1500:
                report["errors"].append(
                    "%s/%s SUBJECT NOT SEEN: %d px moved" % (key, vname, mv))
            if hv < 1500:
                report["errors"].append(
                    "%s/%s HERO REFERENCE NOT SEEN: %d px moved" % (key, vname, hv))
            try:
                os.remove(pn); os.remove(ph)
            except Exception:
                pass
        row["views"] = vrep
        report["tiers"][key] = row

    # --------------------------------------- THE SHEET: three tiers, ONE camera
    G.purge()
    RX, RY = a.rx, a.ry
    scene, eng = scene_setup(RX, RY)
    placed, spans, x = {}, [], 0.0
    for key in TB.ORDER:
        objs, _P = build(key)
        mn, mx, _ = G.world_bounds(objs)
        for o in objs:
            o.location = (o.location.x + (x - mn.x), o.location.y - (mn.y + mx.y) / 2.0,
                          o.location.z - mn.z)
        bpy.context.view_layer.update()
        w = mx.x - mn.x
        placed[key] = objs
        spans.append((key, x, x + w))
        x += w + 0.45
    hero_meshes, _ = add_hero(dx=x + 0.45)
    bpy.context.view_layer.update()
    hmn, hmx, _ = G.world_bounds(hero_meshes)
    total = hmx.x
    subj = [o for v in placed.values() for o in v]
    gmat = L.mat_solid("gnd", (0.21, 0.20, 0.18), 0.95, 0.0)
    # GROUND DEPTH IS MEASURED, NOT 4.2. A fixed 4.2 m fitted the well (1.7 m
    # deep); the market's stage 4 is 9 m deep and the four stages would have
    # stood on a strip narrower than themselves, floating at the front and back.
    smn, smx, _sp = G.world_bounds(subj + hero_meshes)
    gv, gf = L.box(total + 1.6, max(4.2, (smx.y - smn.y) + 1.6), 0.12)
    gnd = L.make("ground", gv, gf, gmat)
    gnd.location = (total / 2.0, 0.0, -0.06)
    bpy.context.view_layer.update()
    allm = subj + hero_meshes + [gnd]
    mn2, mx2, pts = G.world_bounds(allm)
    center = (mn2 + mx2) / 2.0
    radius = max(1.0, (mx2 - mn2).length / 2.0)
    G.add_lights(center, radius, (0.85, 0.88, 0.95))
    cam_d = bpy.data.cameras.new("cam"); cam_d.type = 'ORTHO'
    cam = bpy.data.objects.new("cam", cam_d)
    bpy.context.collection.objects.link(cam); scene.camera = cam
    aim_cam(scene, cam, cam_d, pts, center, radius,
            a.sheet_az, a.sheet_el, RX, RY, pad=1.05)
    sheet = os.path.join(root, "_tiers_side_by_side%s.png" % TAG)
    scene.render.filepath = sheet
    bpy.ops.render.render(write_still=True)

    # per-tier silhouette extent, measured by hiding everything else
    sil = {}
    for key in TB.ORDER:
        for k2, objs in placed.items():
            for o in objs:
                o.hide_render = (k2 != key)
        for o in hero_meshes:
            o.hide_render = True
        gnd.hide_render = True
        p = os.path.join(root, "_sil_%s.png" % key)   # removed after measuring
        scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        arr = G.read_png(p)
        ys, xs = np.where(arr[..., 3] > 0.03)
        sil[key] = {"px": int(len(xs)),
                    "h_px": int(ys.max() - ys.min() + 1) if len(ys) else 0,
                    "w_px": int(xs.max() - xs.min() + 1) if len(xs) else 0}
        try:
            os.remove(p)
        except Exception:
            pass
    for objs in placed.values():
        for o in objs:
            o.hide_render = False
    for o in hero_meshes:
        o.hide_render = False
    gnd.hide_render = False

    sheet_px = alpha_px(sheet)
    scene.render.filepath = os.path.join(root, "_sheet_nosubj%s.png" % TAG)
    for o in subj:
        o.hide_render = True
    bpy.ops.render.render(write_still=True)
    sheet_moved = moved_px(sheet, os.path.join(root, "_sheet_nosubj%s.png" % TAG))
    for o in subj:
        o.hide_render = False
    try:
        os.remove(os.path.join(root, "_sheet_nosubj%s.png" % TAG))
    except Exception:
        pass

    # labels, ON SEPARATE ROWS BY CONSTRUCTION - the probe proved a pixel count
    # cannot see overlap, so the layout prevents it instead of a gate catching it
    from bpy_extras.object_utils import world_to_camera_view as w2c
    buf = G.read_png(sheet)
    h, w = buf.shape[0], buf.shape[1]
    G.draw_text(buf, getattr(TB, "SHEET_TITLE",
                "BELLMIRE TOWN SQUARE - THE WELL, TIER 1 TO 3. ONE PIVOT, ONE CAMERA, ONE SCALE."),
                14, 12, scale=2)
    G.draw_text(buf, "HERO = KAYKIT KNIGHT, IDLE FRAME 1. HEAD BONE 1.2274, HIPS 0.3916 - MEASURED THIS RUN.",
                14, 34, scale=2)
    boxes = []
    for i, (key, x0w, x1w) in enumerate(spans):
        co = w2c(scene, cam, Vector(((x0w + x1w) / 2.0, 0.0, 0.0)))
        px = int(co.x * w)
        t = "%s  %s" % (TB.CANON[key][0].upper(), TB.CANON[key][2].upper())
        tw = 6 * 2 * len(t)
        x0 = max(6, min(w - tw - 6, px - tw // 2))
        # ROW PER TIER, COUNTED FROM THE BOTTOM. The old form was
        # `h - 70 + i * 20`, which hardcoded THREE rows: with the market's four
        # stages the last caption landed at h-10 and its 14-px box ran off the
        # bottom of the buffer, so `buf[y0:y0+14]` would have measured a short
        # slice and the LABEL gate would have scored it from pixels that are
        # not in the picture. Anchored to h-30 so the last row always fits.
        y0 = h - 30 - (len(spans) - 1 - i) * 20
        G.draw_text(buf, t, x0, y0, scale=2)
        boxes.append((key, x0, y0, tw, 14))
    lab = {}
    for key, x0, y0, bw, bh in boxes:
        lab[key] = int((buf[y0:y0 + bh, x0:x0 + bw, 3] > 0.03).sum())
    G.write_png(sheet, buf)

    if sheet_px == 0:
        report["errors"].append("SHEET BLANK")
    if sheet_moved < 4000:
        report["errors"].append("SHEET SUBJECTS NOT SEEN: %d px" % sheet_moved)
    if border_px(sheet) > 0:
        report["errors"].append("SHEET BORDER %d - clipped" % border_px(sheet))
    if not lab:
        report["errors"].append("RED ON EMPTY: zero labels measured")
    for k, v in lab.items():
        if v == 0:
            report["errors"].append("LABEL EMPTY: %s" % k)

    # THE LADDER GATE. Until 28 Nov 07:5x CT `sil` above was measured at the
    # cost of three extra renders per tier, written into the report, and never
    # read by a single error branch - so the 06:46 draft of this file, which
    # framed the sheet three times too far away, printed GREEN exactly like the
    # fixed one. growth="free" is DELIBERATE and is not laziness: the tier-3
    # Fountain (1.64 m) is shorter than the tier-2 roofed Well Kept (2.415 m),
    # so hallgen's monotonic-height rule would fire on the GOOD sheet here.
    # Proof of both claims: tools/art/_laddergate_validate.py.
    report["errors"].extend(T.ladder_gate(
        sil, list(TB.ORDER),
        {k: v["dims"][2] for k, v in report["tiers"].items()},
        RY, growth=getattr(TB, "GROWTH", "free")))

    # ---------------- THE OVERHEAD SHEET. UNGATED, AND THE ARGS SAY WHY.
    oh = {}
    if a.overhead_el > 0:
        aim_cam(scene, cam, cam_d, pts, center, radius,
                a.overhead_az, a.overhead_el, RX, RY, pad=1.05)
        opath = os.path.join(root, "_tiers_overhead%s.png" % TAG)
        scene.render.filepath = opath
        bpy.ops.render.render(write_still=True)
        for o in subj:
            o.hide_render = True
        npath = os.path.join(root, "_oh_nosubj%s.png" % TAG)
        scene.render.filepath = npath
        bpy.ops.render.render(write_still=True)
        omoved = moved_px(opath, npath)
        for o in subj:
            o.hide_render = False
        buf2 = G.read_png(opath)
        h2, w2 = buf2.shape[0], buf2.shape[1]
        G.draw_text(buf2, getattr(TB, "SHEET_TITLE", "") +
                    "  OVERHEAD, AS THE STREAM SEES THE TOWN. NOT LADDER-GATED.",
                    14, 12, scale=2)
        oboxes = []
        for i, (key, x0w, x1w) in enumerate(spans):
            co = w2c(scene, cam, Vector(((x0w + x1w) / 2.0, 0.0, 0.0)))
            px = int(co.x * w2)
            t = "%s  %s" % (TB.CANON[key][0].upper(), TB.CANON[key][2].upper())
            tw = 6 * 2 * len(t)
            x0 = max(6, min(w2 - tw - 6, px - tw // 2))
            y0 = h2 - 30 - (len(spans) - 1 - i) * 20
            G.draw_text(buf2, t, x0, y0, scale=2)
            oboxes.append((key, x0, y0, tw, 14))
        olab = {k: int((buf2[y:y + bh, x:x + bw, 3] > 0.03).sum())
                for k, x, y, bw, bh in oboxes}
        G.write_png(opath, buf2)
        oh = {"path": os.path.relpath(opath, a.repo).replace("\\", "/"),
              "az": a.overhead_az, "el": a.overhead_el,
              "opaque_px": alpha_px(opath), "subject_moved_px": omoved,
              "border_alpha_px": border_px(opath), "label_px": olab,
              "ladder_gated": False,
              "why_ungated": "ladder_gate's scale floor and px/m check are "
                             "calibrated at el 11; above that a tier's pixel "
                             "height is height*cos(el)+depth*sin(el) and both "
                             "read the footprint as a scale error. Judged by eye."}
        if omoved < 4000:
            report["errors"].append("OVERHEAD SHEET SUBJECTS NOT SEEN: %d px" % omoved)
        if oh["border_alpha_px"] > 0:
            report["errors"].append("OVERHEAD SHEET BORDER %d - clipped"
                                    % oh["border_alpha_px"])
        if not olab or min(olab.values()) == 0:
            report["errors"].append("OVERHEAD SHEET LABEL EMPTY: %s" % olab)
        try:
            os.remove(npath)
        except Exception:
            pass
    report["overhead_sheet"] = oh

    report["sheet"] = {"path": os.path.relpath(sheet, a.repo).replace("\\", "/"),
                       "opaque_px": sheet_px, "subject_moved_px": sheet_moved,
                       "border_alpha_px": border_px(sheet), "label_px": lab,
                       "silhouette": sil,
                       "spans": [[s[0], round(s[1], 3), round(s[2], 3)] for s in spans]}
    report["engine"] = eng
    report["verdict"] = "GREEN" if not report["errors"] else "RED"
    with open(os.path.join(root, "_report%s.json" % TAG), "w") as f:
        json.dump(report, f, indent=1)
    print("TOWNBUILD " + json.dumps(report))


main()
