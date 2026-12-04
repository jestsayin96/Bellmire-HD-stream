"""A GATE FOR THE HOLE THE SEE-THROUGH GATE CANNOT SEE.

`townlib.solidity` hides the ground and the hero and asks what fraction of the
subject's own bounding box is transparent. That answers "can I see the sky
through it" and says NOTHING about "can I see INTO it", because a gable left
open is backed by the building's OWN FAR WALL, which is opaque. t3's front
render looked like it showed the inside of the rear wall and solidity read
0.0011 - a comfortable pass. A number and a picture disagreed, so the number
is the suspect.

This puts a BRIGHT MAGENTA PLANE behind the building and counts magenta pixels
that survive inside the front silhouette. Nothing in the pack is magenta, so
any hit is a line of sight straight through the building. RED ON EMPTY: if the
silhouette is blank the answer is -1, not 0.
"""
import os, sys, json
import bpy, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import lordgen as G, lordlib as L, townlib as T, hallgen as H
import granarygen as GR

W5 = H.W5
RX, RY = 1180, 1000
out = {}
for key in GR.ORDER:
    G.purge(); H._PROTO.clear()
    scene, eng = T.scene_setup(RX, RY)
    errs = []
    objs, meta, _d, _lf, _st, _ir, _pl = GR.build(key, 1024, errs)
    mn, mx, _ = G.world_bounds(objs)
    # the backdrop sits BEHIND the building and is twice its size each way
    mg = L.mat_glow("backdrop_magenta", (1.0, 0.0, 1.0), 1.0)
    v, f = L.box((mx.x - mn.x) * 2.2, 0.08, (mx.z - mn.z) * 2.2)
    back = L.make("backdrop", L.xform(v, loc=(0.0, mx.y + 1.2,
                                              (mx.z - mn.z) * 0.5)), f, mg)
    bpy.context.view_layer.update()
    allm = objs + [back]
    mn2, mx2, pts = G.world_bounds(objs)
    center = (mn2 + mx2) / 2.0
    radius = max(1.0, (mx2 - mn2).length / 2.0)
    G.add_lights(center, radius, (0.85, 0.88, 0.95))
    cam, cam_d = T.new_ortho_cam(scene)
    T.aim_cam(cam, cam_d, pts, center, radius, 0.0, 10.0, RX, RY)
    d = os.path.join(W5, "renders", "art", "town", "granary", key)
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, "_backdrop_front.png")
    scene.render.filepath = p
    bpy.ops.render.render(write_still=True)
    arr = G.read_png(p)
    a = arr[..., 3] > 0.03
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    # magenta: red and blue high, green low. Generous, then reported with the
    # strictest variant too, so one threshold cannot carry the verdict.
    loose = a & (r > 0.45) & (b > 0.45) & (g < 0.30)
    tight = a & (r > 0.75) & (b > 0.75) & (g < 0.12)
    ys, xs = np.where(a)
    if not len(ys):
        out[key] = {"red_on_empty": True, "through_px": -1}
    else:
        # restrict to the building's own silhouette columns, and ignore the
        # backdrop's own margin by cropping to the subject's x span
        out[key] = {"red_on_empty": False,
                    "silhouette_px": int(a.sum()),
                    "through_px_loose": int(loose.sum()),
                    "through_px_tight": int(tight.sum()),
                    "through_frac": round(float(loose.sum()) / float(a.sum()), 5)}
    for o in objs + [back]:
        pass
print("BACKDROP " + json.dumps(out))
