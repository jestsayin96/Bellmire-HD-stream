"""_t3crop - THE TWO OBJECTIONS I PUT ON THE FOUNTAIN CONVERSION, ANSWERED BY PICTURE.

  blender -b -noaudio -P tools/art/_t3crop.py -- --repo <repo>

The team lead approved the colourspace conversion of the town palette on MY OWN
two conditions (plan row, ART :34): render the tier-3 BRONZE close crop first,
and check STONE and STONE2 still separate. If the bronze dies or the ashlar
flattens, I say so and the conversion is NOT taken - a disproof is a full
delivery.

*** WHY A CROP AND NOT THE LADDER SHEET. *** The ladder sheet frames 7 m of
town in 900 px. Four bronze nozzles 64 mm across cannot be judged there, and
the 09:34 occlusion document already proved the sheet's camera CANNOT SEE THEM
AT ALL: the upper bowl (r 0.37-0.40 at z 1.18) overhangs the nozzles (r 0.12 ->
0.33 at z 1.09 -> 1.045) completely from above, which is why the tier measured
1.6% warm with the bronze correctly modelled all along.

*** SO THE CAMERA GOES UNDER THE OVERHANG, AND THAT IS THE WHOLE TRICK. ***
A crop shot from the sheet's own high 3/4 would show bowl shadow in BOTH arms
and read "no change" - a PASS with the subject absent, which is the fault I
shipped on the tier-5 spear on 27 Nov. Elevation here is NEGATIVE.

WHAT EACH GATE SEES, AND WHAT IT CANNOT:
  1. BLANK        - opaque px > 0. Cannot see a clipped or wrong subject.
  2. BORDER       - RECORDED, NOT ASSERTED, AND THIS IS DELIBERATE. A close crop
                    is SUPPOSED to bleed off frame; the ladder sheet's
                    border-must-be-empty rule, kept here out of habit, would go
                    RED on a correct crop. The honest framing gate is (3).
  3. SUBJECT SEEN - every group is rendered TWICE through ONE camera, once
                    hidden, and the pixels that MOVED are counted. A missing
                    subject moves zero pixels, so this is the gate that cannot
                    pass an empty frame. It is also the only honest way to ask
                    "can the bronze be SEEN", as opposed to "how BIG is the
                    bronze" - the pass-11 fault, where `mask_of` rendered a
                    group alone and reported 156 px for a face that was not
                    visible at all. RED ON EMPTY per group.
  4. COLOUR       - the real render is sampled AT the moved-pixel mask, so every
                    number below is what the renderer put on screen through
                    shading and shadow, never the authored swatch. Means AND
                    medians AND p25/p75 are published because a mask that spans
                    a lit kerb and a shadowed drum can hide a collapse inside an
                    average. *** THE NUMBER IS THE SUSPECT AND THE PICTURE IS
                    THE EVIDENCE; the summary says what I SAW. ***

CLIPPING IS SET FROM THE FULL MODEL, NEVER FROM THE CROP SUBSET. Taking
clip_start off a 0.2 m subject would put the near plane BEHIND the bowl and
delete the occluder - the crop would then prove the bronze visible by removing
the only reason it is not. That would be a rigged picture.

NOTHING SHIPPED IS WRITTEN. No .glb, no ladder sheet, no live render path.
"""
import argparse, json, math, os, sys

import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordgen as G
import lordlib as L
import townbuild as TB

W5 = r"C:\hd adventure\bellmire-art"
NOZZLE_Z_MAX = 1.30          # above this the only 'iron' is the finial at 1.49


def build_t3(pal):
    """well_t3 merged by slot, with the four spout nozzles kept as their OWN
    object so a with/without diff can name them exactly.

    Whitelisting by name, not by substring, and splitting the nozzles off the
    finial by centroid height - both because `hero_moved_px` once read 20-37k
    ON THE WRONG OBJECT. A difference proves something moved, never what."""
    mats = {s: L.mat_solid("t3_%s" % s, c,
                           0.30 if s == 'water' else (0.42 if s == 'iron' else 0.72),
                           0.55 if s == 'iron' else 0.02)
            for s, c in pal.items()}
    P = TB.BUILDERS["well_t3"]()
    groups = {}
    for verts, faces, slot in P.items:
        key = slot
        if slot == 'iron':
            cz = sum(v[2] for v in verts) / float(len(verts))
            key = 'iron_nozzle' if cz < NOZZLE_Z_MAX else 'iron_finial'
        gv, gf = groups.setdefault(key, ([], []))
        off = len(gv)
        gv.extend(verts)
        gf.extend([tuple(i + off for i in f) for f in faces])
    objs = {}
    for key, (gv, gf) in groups.items():
        slot = 'iron' if key.startswith('iron') else key
        objs[key] = L.make("t3_%s" % key, gv, gf, mats[slot])
    bpy.context.view_layer.update()
    return objs, P


def world_pts(obs):
    pts = []
    for o in obs:
        mw = o.matrix_world
        for v in o.data.vertices:
            pts.append(mw @ v.co)
    return pts


def aim_crop(cam, cam_d, subset_pts, all_pts, az, el, resx, resy, pad):
    """Ortho scale from the CROP subset; near/far planes from the FULL model."""
    a, e = math.radians(az), math.radians(el)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e),
                math.sin(e))).normalized()
    centre = sum(subset_pts, Vector((0, 0, 0))) / float(len(subset_pts))
    span = max((p - centre).length for p in subset_pts)
    cam.location = centre + d * (max(span, 0.3) * 6.0 + 4.0)
    cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    mw = cam.matrix_world
    right = (mw.to_3x3() @ Vector((1, 0, 0))).normalized()
    up = (mw.to_3x3() @ Vector((0, 1, 0))).normalized()
    fwd = (mw.to_3x3() @ Vector((0, 0, -1))).normalized()
    wide = max(abs((p - centre).dot(right)) for p in subset_pts) * 2.0
    tall = max(abs((p - centre).dot(up)) for p in subset_pts) * 2.0
    cam_d.ortho_scale = max(wide, tall * (resx / float(resy))) * pad
    dep = [(p - cam.location).dot(fwd) for p in all_pts]   # FULL model
    cam_d.clip_start = max(0.005, min(dep) - 1.0)
    cam_d.clip_end = max(dep) + 5.0
    return centre


def srgb8(lin):
    c = np.clip(np.asarray(lin, dtype=np.float64), 0.0, 1.0)
    out = np.where(c <= 0.0031308, c * 12.92, 1.055 * np.power(c, 1 / 2.4) - 0.055)
    return np.clip(np.rint(out * 255.0), 0, 255).astype(int)


def stats_at(img, mask):
    """What the RENDERER put on screen inside `mask`, in sRGB 0-255."""
    if int(mask.sum()) == 0:
        return None
    px = srgb8(img[..., :3][mask])
    lum = (0.2126 * px[:, 0] + 0.7152 * px[:, 1] + 0.0722 * px[:, 2])
    return {"n_px": int(mask.sum()),
            "mean_srgb": [int(round(v)) for v in px.mean(axis=0)],
            "median_srgb": [int(v) for v in np.median(px, axis=0)],
            "lum_mean": round(float(lum.mean()), 1),
            "lum_median": round(float(np.median(lum)), 1),
            "lum_p25": round(float(np.percentile(lum, 25)), 1),
            "lum_p75": round(float(np.percentile(lum, 75)), 1)}


def shoot(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return G.read_png(path)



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
    ap.add_argument("--resx", type=int, default=760)
    ap.add_argument("--resy", type=int, default=600)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:]
                      if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "town", "_t3crop")
    os.makedirs(root, exist_ok=True)
    report = {"when_ct": _now_ct(), "arms": {}, "errors": [],
              "engine": None}

    # *** THIS SCRIPT ONLY MEANS ANYTHING BEFORE THE CONVERSION IS TAKEN. ***
    # It builds its CONVERTED arm as `L.srgb(*PAL[3][k])`. Once the take has
    # landed, `PAL` is ALREADY declared through `L.srgb`, so that arm would be
    # converted TWICE - and the sheet would still render, still pass every
    # gate, still look like a careful before/after, and be meaningless. A
    # picture that is wrong in a way no gate can see is the exact failure this
    # lane keeps finding in its own instruments, so the script refuses instead.
    # The committed crop sheet and _t3crop.json ARE the pre-take evidence; to
    # re-shoot them, check out the palette from before the take.
    raw_t3 = TB.PAL[3]['stone']
    if not (abs(raw_t3[0] - 0.68) < 1e-9 and abs(raw_t3[1] - 0.66) < 1e-9):
        print("T3CROP " + json.dumps({"verdict": "REFUSED", "errors": [
            "PAL[3]['stone'] is %r, not the authored (0.68,0.66,0.60) - the "
            "conversion has already been TAKEN, so the CONVERTED arm here "
            "would be double-converted and the sheet would be a lie that "
            "every gate passes. Refusing. The pre-take evidence is already "
            "committed at renders/art/town/_t3crop/." % (tuple(raw_t3),)]}))
        return

    # az 45 faces the i=0 spout exactly (th = TAU*0/4 + pi/4).
    CROPS = (("spout", 45.0, -9.0, 2.6), ("ashlar", 45.0, 11.0, 1.35))
    frames = {}

    for arm, pal in (("SHIPPED", TB.PAL[3]),
                     ("CONVERTED", {k: L.srgb(*v) for k, v in TB.PAL[3].items()})):
        G.purge()
        scene = bpy.context.scene
        eng = G.set_engine(scene)
        report["engine"] = eng
        scene.render.resolution_x, scene.render.resolution_y = a.resx, a.resy
        scene.render.resolution_percentage = 100
        scene.render.film_transparent = True
        scene.render.image_settings.file_format = 'PNG'
        scene.render.image_settings.color_mode = 'RGBA'
        if scene.world is None:
            scene.world = bpy.data.worlds.new("w")
        scene.world.use_nodes = True
        bg = next((n for n in scene.world.node_tree.nodes
                   if n.type == 'BACKGROUND'), None)
        if bg:
            bg.inputs['Color'].default_value = (0.055, 0.06, 0.075, 1.0)
            bg.inputs['Strength'].default_value = 1.0

        objs, P = build_t3(pal)
        gmat = L.mat_solid("gnd", (0.21, 0.20, 0.18), 0.95, 0.0)
        gv, gf = L.box(7.0, 7.0, 0.12)
        gnd = L.make("ground", gv, gf, gmat)
        gnd.location = (0.0, 0.0, -0.06)
        bpy.context.view_layer.update()

        all_obs = list(objs.values())
        all_pts = world_pts(all_obs)
        mn = Vector((min(p.x for p in all_pts), min(p.y for p in all_pts),
                     min(p.z for p in all_pts)))
        mx = Vector((max(p.x for p in all_pts), max(p.y for p in all_pts),
                     max(p.z for p in all_pts)))
        centre_full = (mn + mx) / 2.0
        radius_full = max(0.6, (mx - mn).length / 2.0)
        # Lights off the WHOLE fountain, so the crop's shading is the shading
        # the ladder sheet would give it - a crop lit for itself is a different
        # picture and would not settle anything about the shipped sheet.
        G.add_lights(centre_full, radius_full, (0.85, 0.88, 0.95))
        cam_d = bpy.data.cameras.new("cam")
        cam_d.type = 'ORTHO'
        cam = bpy.data.objects.new("cam", cam_d)
        bpy.context.collection.objects.link(cam)
        scene.camera = cam
        full_pts = all_pts + world_pts([gnd])

        arep = {"pal_linear": {k: [round(float(c), 6) for c in v]
                               for k, v in pal.items()},
                "pal_renders_srgb8": {k: [int(c) for c in srgb8(v)]
                                      for k, v in pal.items()},
                "crops": {}}

        for cname, az, el, pad in CROPS:
            if cname == "spout":
                subset = world_pts([objs["iron_nozzle"]])
                measure = ("iron_nozzle", "stone", "stone2")
            else:
                # the kerb steps (stone2) against the basin wall and cap (stone)
                # - adjacent and comparably lit, which is the real question.
                subset = [p for p in world_pts([objs["stone"], objs["stone2"]])
                          if p.z <= 0.52 and (p.x + p.y) > 0.4]
                measure = ("stone", "stone2")
            if not subset:
                report["errors"].append("RED ON EMPTY: %s/%s subset is empty"
                                        % (arm, cname))
                continue
            aim_crop(cam, cam_d, subset, full_pts, az, el, a.resx, a.resy, pad)
            base = os.path.join(root, "%s_%s.png" % (cname, arm))
            img = shoot(scene, base)
            opaque = (img[..., 3] > 0.03)
            e = np.concatenate([img[0, :, 3], img[-1, :, 3],
                                img[:, 0, 3], img[:, -1, 3]])
            crep = {"path": os.path.relpath(base, a.repo).replace("\\", "/"),
                    "opaque_px": int(opaque.sum()),
                    "border_alpha_px": int((e > 0.03).sum()),
                    "fill_frac": round(float(opaque.mean()), 4),
                    "groups": {}}
            if crep["opaque_px"] == 0:
                report["errors"].append("BLANK: %s/%s" % (arm, cname))

            for gname in measure:
                ob = objs[gname]
                ob.hide_render = True
                nimg = shoot(scene, os.path.join(root, "_no_%s_%s_%s.png"
                                                 % (cname, gname, arm)))
                ob.hide_render = False
                mask = (np.abs(img - nimg).max(axis=2) > 0.02)
                st = stats_at(img, mask)
                floor = 150 if gname == "iron_nozzle" else 300
                if st is None or st["n_px"] < floor:
                    report["errors"].append(
                        "RED ON EMPTY: %s/%s/%s moved %d px, floor %d - the "
                        "crop cannot SEE it, so no colour below means anything"
                        % (arm, cname, gname,
                           0 if st is None else st["n_px"], floor))
                crep["groups"][gname] = st
            g = crep["groups"]
            if g.get("stone") and g.get("stone2"):
                crep["stone_vs_stone2"] = {
                    "d_lum_median": round(g["stone"]["lum_median"]
                                          - g["stone2"]["lum_median"], 1),
                    "d_mean_srgb": [int(g["stone"]["mean_srgb"][i]
                                        - g["stone2"]["mean_srgb"][i])
                                    for i in range(3)]}
            arep["crops"][cname] = crep
            frames[(arm, cname)] = base
        report["arms"][arm] = arep

    # ------------------------------------------------- the 2x2 contact sheet
    order = [("spout", "SHIPPED"), ("spout", "CONVERTED"),
             ("ashlar", "SHIPPED"), ("ashlar", "CONVERTED")]
    tiles = [frames.get((arm, c)) for c, arm in order]
    if all(t and os.path.isfile(t) for t in tiles):
        ims = [G.read_png(t) for t in tiles]
        h, w = ims[0].shape[0], ims[0].shape[1]
        pad_t, gut = 86, 14
        H = pad_t + h * 2 + gut * 3 + 34
        W = w * 2 + gut * 3
        buf = np.zeros((H, W, 4), dtype=np.float32)
        buf[..., 0:3] = 0.055
        buf[..., 3] = 1.0
        for i, im in enumerate(ims):
            r, c = i // 2, i % 2
            y0 = pad_t + gut + r * (h + gut + 30)
            x0 = gut + c * (w + gut)
            if y0 + h <= H and x0 + w <= W:
                al = im[..., 3:4]
                buf[y0:y0 + h, x0:x0 + w, 0:3] = (
                    im[..., :3] * al + buf[y0:y0 + h, x0:x0 + w, 0:3] * (1 - al))
        G.draw_text(buf, "THE FOUNTAIN - TIER 3 - MY TWO OBJECTIONS, SHOT CLOSE", 14, 12, scale=2)
        G.draw_text(buf, "TOP: BRONZE SPOUT, CAMERA UNDER THE BOWL OVERHANG (EL -9). BOTTOM: KERB STONE2 vs BASIN STONE.", 14, 36, scale=1)
        G.draw_text(buf, "LEFT = SHIPPED (AUTHORED AS LINEAR). RIGHT = CONVERTED (SAME SWATCH READ AS SRGB).", 14, 52, scale=1)
        lab = {}
        for i, (c, arm) in enumerate(order):
            r, cc = i // 2, i % 2
            ty = pad_t + gut + r * (h + gut + 30) + h + 6
            tx = gut + cc * (w + gut)
            before = int((buf[..., 3] > 0.0).sum())
            G.draw_text(buf, "%s  %s" % (c.upper(), arm), tx, ty, scale=2)
            sub = buf[ty:ty + 16, tx:tx + 300, 0]
            lab["%s_%s" % (c, arm)] = int((sub > 0.5).sum())
        sheet = os.path.join(root, "_t3crop_2x2.png")
        G.write_png(sheet, buf)
        report["sheet"] = {"path": os.path.relpath(sheet, a.repo).replace("\\", "/"),
                           "label_px": lab}
        if not lab or min(lab.values()) <= 0:
            report["errors"].append("LABEL EMPTY on the 2x2 sheet")
    else:
        report["errors"].append("SHEET: a tile is missing, no 2x2 written")

    report["verdict"] = "RED" if report["errors"] else "GREEN"
    with open(os.path.join(root, "_t3crop.json"), "w") as f:
        json.dump(report, f, indent=1)
    print("T3CROP " + json.dumps({"verdict": report["verdict"],
                                  "errors": report["errors"]}))


if __name__ == "__main__":
    main()
