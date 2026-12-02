"""_bowsheet - THE SIDE-BY-SIDE THE TIER LADDER IS ACTUALLY JUDGED ON.

  blender -b -noaudio -P tools/art/_bowsheet.py -- --repo <repo> [--carry inherited_golden]

A tier variant is not done until the tiers are rendered SIDE BY SIDE and the
progression reads AT A GLANCE. That is the acceptance test and no number in
_carry_report.json asserts it - so this exists to be LOOKED AT, not scored.

Composited in numpy inside Blender: there is no PIL and no system Python on
this machine. Images are read as Non-Color so sRGB bytes round-trip instead of
being gamma-shifted twice.

RED ON EMPTY: a cell whose source PNG is missing, or which composites to zero
opaque pixels, FAILS the sheet rather than leaving a quiet transparent gap -
a sheet with a hole in it looks exactly like a sheet of a missing subject.
"""
import os, sys, json, argparse
import bpy
import numpy as np

CELLS = [
    ("t1", "tier1"), ("t2", "tier2"), ("t3", "tier3"), ("t4", "tier4"),
    ("t5 SHIPPED", "control_t5_golden"),
    ("NOW t1-t4", "control_t1_t4_shipped"),
]


def load(path):
    img = bpy.data.images.load(path, check_existing=False)
    img.colorspace_settings.name = 'Non-Color'
    w, h = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    return np.flipud(a)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    ap.add_argument("--carry", default="inherited_golden")
    ap.add_argument("--view", default="front")
    ap.add_argument("--out", default=None)
    a = ap.parse_args(argv)
    root = os.path.join(a.repo, "renders", "art", "bows")

    tiles, missing, blank = [], [], []
    for label, d in CELLS:
        carry = a.carry
        if d == "control_t1_t4_shipped":
            carry = "engine_today"   # its SHIPPED carry, not a proposal
        p = os.path.join(root, d, carry, "%s.png" % a.view)
        if not os.path.exists(p):
            missing.append(p)
            continue
        t = load(p)
        if int(np.count_nonzero(t[:, :, 3] > 0.5)) == 0:
            blank.append(label)
        tiles.append((label, t))
    if missing:
        raise SystemExit("BOWSHEET FAIL - RED ON EMPTY, missing cells: %s" % missing)
    if blank:
        raise SystemExit("BOWSHEET FAIL - RED ON EMPTY, cells with no opaque "
                         "pixels: %s" % blank)

    h, w = tiles[0][1].shape[:2]
    sheet = np.zeros((h, w * len(tiles), 4), dtype=np.float32)
    # flat mid grey behind everything: a transparent sheet viewed on a dark
    # background hides a dark bow, which is precisely the read being judged.
    sheet[:, :, :3] = 0.60
    sheet[:, :, 3] = 1.0
    for i, (label, t) in enumerate(tiles):
        al = t[:, :, 3:4]
        x0 = i * w
        sheet[:, x0:x0 + w, :3] = t[:, :, :3] * al + sheet[:, x0:x0 + w, :3] * (1 - al)
        if i:
            sheet[:, x0:x0 + 2, :3] = 0.15

    out = a.out or os.path.join(root, "_tiers_side_by_side_%s_%s.png" % (a.carry, a.view))
    img = bpy.data.images.new("sheet", width=sheet.shape[1], height=sheet.shape[0], alpha=True)
    img.colorspace_settings.name = 'Non-Color'
    img.pixels = np.flipud(sheet).ravel().tolist()
    img.filepath_raw = out
    img.file_format = 'PNG'
    img.save()
    print("BOWSHEET " + json.dumps(dict(out=os.path.relpath(out, a.repo),
          cells=[c[0] for c in tiles], carry=a.carry, view=a.view,
          size=[sheet.shape[1], sheet.shape[0]])))


if __name__ == "__main__":
    main()
