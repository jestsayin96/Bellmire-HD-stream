"""townsurvey - ONE SHEET FOR THE WHOLE TOWN: every tiered building, three tiers, side by side, beside the Knight.

  blender -b -noaudio -P tools/art/townsurvey.py -- --repo <repo> [--only a,b] [--out renders/art/town_survey]

WHY. Every ladder was proven in its OWN generator, at its OWN scale, on a different day. Nobody has put them
in one place. The standing order is that the town must visibly grow with the level; this is the one place a
reader can see all 40 ladders and say which tier does NOT read as richer than the one before.

IT RENDERS THE SHIPPED GLB, NOT THE GENERATOR: what the game will load is what is judged.

PER FAMILY (one camera, one ortho scale, Knight at the left, three tiers left to right t1 t2 t3):
  BLANK        opaque px > 0
  BORDER       zero alpha on the 1-px frame (the ground is cut to stay inside the frame)
  SUBJECT SEEN each tier hidden in turn: pixels that MOVE must be > 1500 (a missing tier moves zero)
  HERO SEEN    the Knight hidden: pixels that move > 150
  GROWTH       tier dims in metres. NOT a gate - a ladder may grow by richness - a WARN when t2/t3 match the
               tier below to within 3% on all three axes, so the eye is sent to LOOK at it first.
WHAT THESE CANNOT SEE: whether t3 reads richer than t1. Only looking says that.
"""
import argparse, json, math, os, sys, time, glob
import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordgen as G
import lordlib as L
import townlib as T

SKIP = {"wall": "unit-box mesh: the engine stretches it per segment (wallgen.py), so a standalone render is a cube"}


def families(repo):
    out = []
    for sub in ("buildings", "props/street", "props/vendor_carts"):
        for f in sorted(glob.glob(os.path.join(repo, "assets", *sub.split("/"), "*_t1.glb"))):
            b = os.path.basename(f)[:-len("_t1.glb")]
            tiers = [f.replace("_t1.glb", "_t%d.glb" % t) for t in (1, 2, 3)]
            if all(os.path.isfile(p) for p in tiers):
                out.append((b.replace("town_", "", 1) if b.startswith("town_") else b, sub, tiers))
    return out


def import_glb(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == 'MESH']
    roots = [o for o in new if o.parent is None]
    return meshes, roots


def label(text, cam, center, right, up, wide, tall):
    cu = bpy.data.curves.new("lbl", 'FONT')
    cu.body = text
    cu.size = max(0.15, wide * 0.022)
    ob = bpy.data.objects.new("lbl", cu)
    bpy.context.collection.objects.link(ob)
    ob.rotation_euler = cam.rotation_euler
    ob.location = center - right * (wide * 0.47) + up * (tall * 0.5 - cu.size * 1.8)
    m = bpy.data.materials.new("lblm"); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs['Color'].default_value = (1, 0.95, 0.8, 1); em.inputs['Strength'].default_value = 3.0
    o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(em.outputs[0], o.inputs[0])
    cu.materials.append(m)
    return ob


def shoot(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def one(fam, sub, paths, outdir, resx, resy):
    G.purge()
    scene, eng = T.scene_setup(resx, resy)
    tiers = []
    for p in paths:
        m, r = import_glb(p)
        bpy.context.view_layer.update()
        mn, mx, _ = G.world_bounds(m)
        tiers.append({"meshes": m, "roots": r, "mn": mn, "mx": mx})
    maxw = max(t["mx"].x - t["mn"].x for t in tiers)
    gap = max(0.6, maxw * 0.18)
    x = 0.0
    for t in tiers:
        w = t["mx"].x - t["mn"].x
        cx = (t["mn"].x + t["mx"].x) / 2.0
        cy = (t["mn"].y + t["mx"].y) / 2.0
        dx, dy, dz = x + w / 2.0 - cx, -cy, -t["mn"].z
        for r in t["roots"]:
            r.location = (r.location.x + dx, r.location.y + dy, r.location.z + dz)
        x += w + gap
    bpy.context.view_layer.update()
    for t in tiers:
        t["mn"], t["mx"], _ = G.world_bounds(t["meshes"])
    allm = [m for t in tiers for m in t["meshes"]]
    mn, mx, _ = G.world_bounds(allm)
    hero, _all = T.add_hero(mn.x - 1.2)
    maxd = max(t["mx"].y - t["mn"].y for t in tiers)
    gnd = T.ground_plane((mx.x - mn.x) + 2.6, maxd + 1.8, cx=(mn.x + mx.x) / 2.0 - 0.6)
    bpy.context.view_layer.update()
    smn, smx, spts = G.world_bounds(allm + hero)
    cmn, cmx, cpts = G.world_bounds(allm + hero + [gnd])
    center = (smn + smx) / 2.0
    radius = max(0.6, (cmx - cmn).length / 2.0)
    G.add_lights(center, radius, (0.85, 0.88, 0.95))
    cam, cam_d = T.new_ortho_cam(scene)
    T.aim_cam(cam, cam_d, spts, center, radius, 24.0, 11.0, resx, resy, pad=1.38, clip_pts=cpts)
    m3 = cam.matrix_world.to_3x3()
    right = (m3 @ Vector((1, 0, 0))).normalized(); up = (m3 @ Vector((0, 1, 0))).normalized()
    lb = label("%s   (Knight | tier 1 | tier 2 | tier 3)" % fam, cam, center, right, up,
               cam_d.ortho_scale, cam_d.ortho_scale * resy / float(resx))
    p = os.path.join(outdir, fam + ".png")
    shoot(scene, p)
    rep = {"family": fam, "src": sub, "opaque_px": T.alpha_px(p), "border_alpha_px": T.border_px(p), "tiers": [], "errors": [], "warns": []}
    for i, t in enumerate(tiers):
        for o in t["meshes"]:
            o.hide_render = True
        pn = os.path.join(outdir, "_no_%s_t%d.png" % (fam, i + 1))
        shoot(scene, pn)
        mv = T.moved_px(p, pn)
        for o in t["meshes"]:
            o.hide_render = False
        d = [round(v, 3) for v in (t["mx"].x - t["mn"].x, t["mx"].y - t["mn"].y, t["mx"].z - t["mn"].z)]
        rep["tiers"].append({"tier": i + 1, "dims_m": d, "moved_px": mv, "verts": sum(len(o.data.vertices) for o in t["meshes"]),
                             "glb_kb": round(os.path.getsize(paths[i]) / 1024.0, 1)})
        if mv < 1500:
            rep["errors"].append("t%d SUBJECT NOT SEEN (%d px)" % (i + 1, mv))
        os.remove(pn)
    for o in hero:
        o.hide_render = True
    ph = os.path.join(outdir, "_nohero_%s.png" % fam)
    shoot(scene, ph)
    hv = T.moved_px(p, ph); os.remove(ph)
    rep["hero_moved_px"] = hv
    if hv < 150:
        rep["errors"].append("HERO NOT SEEN (%d px)" % hv)
    if rep["opaque_px"] == 0:
        rep["errors"].append("BLANK")
    if rep["border_alpha_px"] > 0:
        rep["errors"].append("BORDER touched (%d px)" % rep["border_alpha_px"])
    ds = [t["dims_m"] for t in rep["tiers"]]
    for k in (1, 2):
        if all(abs(ds[k][a] - ds[k - 1][a]) <= 0.03 * max(ds[k - 1][a], 0.01) for a in range(3)):
            rep["warns"].append("t%d same size as t%d within 3%% on all axes - LOOK" % (k + 1, k))
    return rep


def sheets(outdir, names, per=16):
    scale_rows = []
    for i in range(0, len(names), per):
        chunk = names[i:i + per]
        tiles = []
        for n in chunk:
            a = G.read_png(os.path.join(outdir, n + ".png"))
            bg = np.array([0.055, 0.06, 0.075], dtype=np.float32)
            rgb = a[..., :3] * a[..., 3:4] + bg * (1 - a[..., 3:4])
            h, w = rgb.shape[:2]
            rgb = rgb[:h // 2 * 2, :w // 2 * 2].reshape(h // 2, 2, w // 2, 2, 3).mean(axis=(1, 3))
            tiles.append(rgb)
        th, tw = tiles[0].shape[:2]
        rows = (len(tiles) + 1) // 2
        sheet = np.zeros((rows * th, 2 * tw, 3), dtype=np.float32) + bg
        for k, t in enumerate(tiles):
            r, c = divmod(k, 2)
            sheet[r * th:(r + 1) * th, c * tw:(c + 1) * tw] = t
        rgba = np.concatenate([sheet, np.ones(sheet.shape[:2] + (1,), dtype=np.float32)], axis=2)[::-1]
        name = "SURVEY_SHEET_%d.png" % (i // per + 1)
        img = bpy.data.images.new(name, rgba.shape[1], rgba.shape[0], alpha=True)
        img.pixels.foreach_set(rgba.ravel()); img.filepath_raw = os.path.join(outdir, name); img.file_format = 'PNG'; img.save()
        scale_rows.append({"sheet": name, "families": chunk})
    return scale_rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=r"C:\hd adventure\bellmire-art")
    ap.add_argument("--out", default=os.path.join("renders", "art", "town_survey"))
    ap.add_argument("--only", default="")
    ap.add_argument("--resx", type=int, default=1500)
    ap.add_argument("--resy", type=int, default=520)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])
    outdir = os.path.join(a.repo, a.out); os.makedirs(outdir, exist_ok=True)
    only = set(x for x in a.only.split(",") if x)
    fams = [f for f in families(a.repo) if f[0] not in SKIP and (not only or f[0] in only)]
    report = {"families": [], "skipped": SKIP, "red": []}
    for fam, sub, paths in fams:
        t0 = time.time()
        try:
            r = one(fam, sub, paths, outdir, a.resx, a.resy)
        except Exception as e:
            r = {"family": fam, "errors": ["EXCEPTION " + repr(e)], "warns": [], "tiers": []}
        report["families"].append(r)
        if r["errors"]:
            report["red"].append(fam)
        print("DONE %s %.1fs errors=%s warns=%s" % (fam, time.time() - t0, r["errors"], r["warns"]), flush=True)
        json.dump(report, open(os.path.join(outdir, "_report.json"), "w"), indent=1)
    ok = [r["family"] for r in report["families"] if os.path.isfile(os.path.join(outdir, r["family"] + ".png"))]
    if not only:
        report["sheets"] = sheets(outdir, ok)
    json.dump(report, open(os.path.join(outdir, "_report.json"), "w"), indent=1)
    print("ALLDONE red=%s" % report["red"], flush=True)


main()
