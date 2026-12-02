"""_s180_gablediag - WHAT IS THE WHITE TRIANGLE ON THE TIER-2 HALL?

The 14:58 row says "T2's FRONT GABLE RENDERS AS FLAT UNTEXTURED WHITE".
I read the shipped GLB's own JSON chunk first and it DISAGREES: the `gable`
primitive carries MI_Plaster, a baseColorTexture pointing at
T_Plaster_BaseColor, and a real TEXCOORD_0 spanning 4.23 x 7.57 UV units.
So the material/UV explanation cannot be the cause, and a fix aimed at it
would be a change that looks like a fix and is not one.

This asks the VIEWER'S question instead: render with and without the gable
objects through ONE camera and count the pixels that MOVED (townlib gate 3).
If the white triangle vanishes it IS the gable; if it does not, the row names
the wrong object and the real culprit is whatever is still there.

WHAT THIS GATE CANNOT SEE: it proves which object owns those pixels, not
whether the colour is right. So it also reports the moved pixels' own mean and
standard deviation - a textured surface varies, a flat one does not - and it
reports them for TIER 1's gable too, which the row says is fine, so there is a
known-good number beside the suspect one instead of a bare threshold.
"""
import json, os, sys, math
import bpy, numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import lordgen as G, lordlib as L, townlib as T

W5 = r"C:\hd adventure\bellmire-art"
BLD = os.path.join(W5, "assets", "buildings")
OUT = os.path.join(W5, "renders", "art", "town", "_s180")
os.makedirs(OUT, exist_ok=True)
RX, RY = 1000, 900


def load(name):
    G.purge()
    sc = bpy.context.scene
    G.set_engine(sc)
    sc.render.resolution_x, sc.render.resolution_y = RX, RY
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    if sc.world is None: sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    bg = next((n for n in sc.world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs['Color'].default_value = (0.055, 0.06, 0.075, 1.0)
        bg.inputs['Strength'].default_value = 1.0
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(BLD, name))
    objs = [o for o in bpy.data.objects if o not in before and o.type == 'MESH']
    bpy.context.view_layer.update()
    return sc, objs


def shoot(sc, objs, path, az, el, center, radius, pts):
    cam = bpy.data.objects.get("diagcam")
    if cam is None:
        cd = bpy.data.cameras.new("diagcam"); cd.type = 'ORTHO'
        cam = bpy.data.objects.new("diagcam", cd); sc.collection.objects.link(cam)
    sc.camera = cam
    T.aim_cam(cam, cam.data, pts, center, radius, az, el, RX, RY)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def stats(full, hidden):
    a, b = G.read_png(full), G.read_png(hidden)
    m = np.abs(a - b).max(axis=2) > 0.02
    n = int(m.sum())
    if n == 0:
        return {"px": 0, "RED_ON_EMPTY": True}
    ys, xs = np.where(m)
    rgb = a[..., :3][m]
    lum = rgb @ np.array([0.2126, 0.7152, 0.0722])
    return {"px": n, "h_px": int(ys.max() - ys.min() + 1),
            "w_px": int(xs.max() - xs.min() + 1),
            "mean_rgb": [round(float(x), 4) for x in rgb.mean(axis=0)],
            "lum_mean": round(float(lum.mean()), 4),
            "lum_std": round(float(lum.std()), 5),
            "lum_p05": round(float(np.percentile(lum, 5)), 4),
            "lum_p95": round(float(np.percentile(lum, 95)), 4)}


def run(tier, az, el):
    sc, objs = load("town_hall_t%d.glb" % tier)
    mn, mx, pts = G.world_bounds(objs)
    center = (mn + mx) / 2.0
    radius = max(1.0, (mx - mn).length / 2.0)
    tag = "t%d_az%d" % (tier, int(az))
    full = os.path.join(OUT, tag + "_full.png")
    shoot(sc, objs, full, az, el, center, radius, pts)

    res = {"tier": tier, "az": az,
           "bounds": {"x": [round(mn.x, 3), round(mx.x, 3)],
                      "y": [round(mn.y, 3), round(mx.y, 3)],
                      "z": [round(mn.z, 3), round(mx.z, 3)],
                      "footprint_x_m": round(mx.x - mn.x, 3),
                      "footprint_y_m": round(mx.y - mn.y, 3)}}

    groups = {"gable_panel": lambda n: n.split(".")[0] == "gable",
              "gable_timber": lambda n: n.split(".")[0] == "gable_timber"}
    for gname, pred in groups.items():
        hit = [o for o in objs if pred(o.name)]
        if not hit:
            res[gname] = {"n_objs": 0, "NOT_PRESENT": True}; continue
        for o in hit: o.hide_render = True
        hid = os.path.join(OUT, "%s_no_%s.png" % (tag, gname))
        shoot(sc, objs, hid, az, el, center, radius, pts)
        for o in hit: o.hide_render = False
        s = stats(full, hid); s["n_objs"] = len(hit)
        res[gname] = s
    res["blank_opaque_px"] = T.alpha_px(full)
    res["border_px"] = T.border_px(full)
    return res


def main():
    out = []
    for tier in (1, 2):
        for az in (0.0, 180.0):
            out.append(run(tier, az, 10.0))
    p = os.path.join(OUT, "_gablediag.json")
    json.dump(out, open(p, "w"), indent=1)
    for r in out:
        print("TIER %d az=%3d  footprint %.2f x %.2f" % (
            r["tier"], r["az"], r["bounds"]["footprint_x_m"], r["bounds"]["footprint_y_m"]))
        for k in ("gable_panel", "gable_timber"):
            print("    %-13s %s" % (k, json.dumps(r[k])))
    print("S180_GABLEDIAG OK ->", p)


main()
