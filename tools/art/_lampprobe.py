"""_lampprobe - CAN THE LAMP'S FLAME BE SEEN AT ALL?

  blender -b -noaudio -P tools/art/_lampprobe.py -- --repo <repo>

28 Nov 2026, ~17:0x CT. Art lane, found while sweeping `FLAME` for colour
space (the 16:2x row). Before changing what colour the flame is, I read what
the lamp is MADE of, in `hallgen.lamp`:

    lamp_box   = box(0.26, 0.26, 0.30) at z0 + 1.18   ->  +/-0.130, +/-0.150
    lamp_flame = box(0.15, 0.15, 0.18) at z0 + 1.18   ->  +/-0.075, +/-0.090

The flame is a solid cube sitting ENTIRELY INSIDE a solid opaque iron cube,
concentric with it, with 55 mm of iron on every side. If that reading is
right, the emission has never reached a single pixel of any render this lane
has ever shipped, the tier-2 "lamp at the door" has never glowed, and
recolouring `FLAME` would have been a fix to a surface nobody can see - which
is PASS 11 ALL OVER AGAIN, where `head_glow_px: 156` was printed beside the
true sentence "the head now has no face at all".

So it is not asserted from the arithmetic. This asks THE VIEWER'S QUESTION the
way pass 11 settled it: render the lamp twice through ONE camera - once with
the flame emitting, once with it pure black - and count the pixels that MOVED.
The renderer does the occlusion; nobody has to be clever about it.

*** AND THE GATE IS BUILT TO FAIL WITH THE SUBJECT ABSENT. *** A moved-pixel
count of 0 is ALSO what an empty frame gives, and an empty frame is this
lane's oldest failure. So `lamp_px` - the opaque pixels of the lamp itself -
is measured in the same pass and the verdict is RED unless the lamp is
actually in the picture. 0 moved with 0 lamp px is a BROKEN PROBE; 0 moved
with the lamp plainly there is the finding.
"""
import argparse, json, os, sys

import bpy, numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordlib as L
import hallgen as H


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def shoot(path, flame_rgb, res=512):
    clean()
    objs = []
    # *** CALL THE SHIPPING BUILDER, DO NOT RE-TYPE IT. *** The first version
    # of this probe duplicated `hallgen.lamp`'s boxes here, which would have
    # let the probe keep passing on geometry the hall no longer builds - a
    # gate measuring its own copy of the subject. It calls the real function
    # and then OVERRIDES the emission colour on the material the function
    # made, so what is rendered is always what the hall ships.
    H.lamp(objs, 0.0, 0.0, 0.0)
    hit = 0
    for m in bpy.data.materials:
        if not m.name.startswith("lamp_flame") or m.node_tree is None:
            continue
        for n in m.node_tree.nodes:
            if n.type == 'EMISSION':
                n.inputs['Color'].default_value = (flame_rgb[0], flame_rgb[1],
                                                   flame_rgb[2], 1.0)
                hit += 1
    # RED ON EMPTY, AGAIN: if the override matched no emission node the two
    # renders are identical for a reason that has nothing to do with occlusion
    # and moved_px 0 would be a lie.
    assert hit > 0, "no lamp_flame emission node found - probe cannot measure"

    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    cam_d = bpy.data.cameras.new("c")
    cam_d.type = 'ORTHO'
    cam_d.ortho_scale = 0.85          # tight on the lantern head
    cam_d.clip_start, cam_d.clip_end = 0.01, 50.0
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    cam.location = (0.0, -3.0, 1.18)
    cam.rotation_euler = (1.5708, 0.0, 0.0)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("s", 'SUN'))
    sun.data.energy = 3.0
    sun.rotation_euler = (0.9, 0.0, -0.7)
    sc.collection.objects.link(sun)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = 'Non-Color'
    a = np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)
    bpy.data.images.remove(im)
    return a


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=H.W5)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:]
                      if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "town", "_lamp")
    os.makedirs(root, exist_ok=True)
    pa = os.path.join(root, "flame_on.png")
    pb = os.path.join(root, "flame_black.png")
    A = shoot(pa, H.FLAME)
    B = shoot(pb, (0.0, 0.0, 0.0))

    lamp_px = int((A[..., 3] > 0.03).sum())
    d = np.abs(A[..., :3] - B[..., :3]).max(axis=2)
    moved = int((d > 0.004).sum())            # ~1/255
    errs = []
    if lamp_px == 0:
        errs.append("lamp_px == 0 - THE SUBJECT IS NOT IN THE FRAME. This "
                    "probe is broken; moved=0 means nothing.")
    out = {"lamp_px": lamp_px, "moved_px": moved,
           "frame_px": int(A.shape[0] * A.shape[1]),
           "flame_visible": bool(moved > 0 and lamp_px > 0),
           "errors": errs,
           "verdict": "RED" if errs else "GREEN"}
    with open(os.path.join(root, "_lampprobe.json"), "w") as f:
        json.dump(out, f, indent=1)
    print("LAMPPROBE " + json.dumps(out))


if __name__ == "__main__":
    main()
