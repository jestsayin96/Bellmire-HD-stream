"""_staffsheet - composite the staff's carries into ONE contact sheet I can look at.

  blender -b -noaudio -P tools/art/_staffsheet.py -- --repo <repo>

Rows are the three carries, columns are front/side/back. The engine fallback
row is FIRST and is the BEFORE picture - what gear.gd does with this path with
no wiring from any lane.

Blender has numpy and NO PIL, so every image is read as Non-Color so the sRGB
bytes round-trip instead of being gamma-mangled twice. The sheet is composited
over a mid grey because the renders are RGBA with film_transparent and a
transparent PNG viewed on a dark page hides exactly the dark gold this piece
is made of - which would make me judge a picture the viewer never sees.
"""
import os, sys, argparse
import bpy, numpy as np

ROWS = ["engine_fallback", "up_roll00", "up_roll15"]
COLS = ["front", "side", "back"]
BG = 0.45


def load(p):
    img = bpy.data.images.load(p)
    img.colorspace_settings.name = 'Non-Color'
    w, h = img.size
    a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(img)
    return a[::-1]            # Blender rows are bottom-up


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    ap = argparse.ArgumentParser(); ap.add_argument("--repo", required=True)
    a = ap.parse_args(argv)
    root = os.path.join(a.repo, "renders", "art", "staff")
    tiles, miss = {}, []
    for r in ROWS:
        for c in COLS:
            p = os.path.join(root, r, c + ".png")
            if not os.path.exists(p):
                miss.append(p); continue
            tiles[(r, c)] = load(p)
    if miss:
        raise SystemExit("STAFFSHEET FAIL - missing tiles: %s" % miss)
    h, w, _ = next(iter(tiles.values())).shape
    G = 6
    H = len(ROWS) * h + (len(ROWS) + 1) * G
    W = len(COLS) * w + (len(COLS) + 1) * G
    sheet = np.full((H, W, 4), BG, dtype=np.float32); sheet[..., 3] = 1.0
    # a thin bright rule under the chosen row is NOT drawn - the sheet must not
    # tell me which one to prefer before I have looked at it.
    for i, r in enumerate(ROWS):
        for j, c in enumerate(COLS):
            t = tiles[(r, c)]
            y, x = G + i * (h + G), G + j * (w + G)
            al = t[..., 3:4]
            sheet[y:y + h, x:x + w, :3] = t[..., :3] * al + BG * (1.0 - al)
    out = os.path.join(root, "_carries_contact_sheet.png")
    im = bpy.data.images.new("sheet", W, H, alpha=True)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels = sheet[::-1].ravel().tolist()
    im.filepath_raw = out
    im.file_format = 'PNG'
    im.save()
    # RED ON EMPTY: a sheet of nothing is a pass to any eye that only checks it exists
    opaque = int((sheet[..., :3].max(axis=2) > BG + 0.02).sum())
    if opaque < 5000:
        raise SystemExit("STAFFSHEET FAIL - sheet is effectively blank (%d px differ from bg)" % opaque)
    print("STAFFSHEET OK %dx%d rows=%s cols=%s differing_px=%d bytes=%d out=%s"
          % (W, H, ",".join(ROWS), ",".join(COLS), opaque, os.path.getsize(out), out))


main()
