"""gearicons - hub icons for the NAMED WEAPONS (data/items.json equipment.weapons, 107 items).

  blender -b -noaudio -P tools/art/gearicons.py -- --repo <repo> [--limit N] [--only key,key] [--res 256]

The 520-icon ladder covers rings, amulets, cloaks, boots, gloves, hats and banners. The hub's
equipment grid (H84) has a Main hand slot and until now it drew a generic blade/blunt glyph for every
weapon. This gives each named weapon its own face, rendered from the SAME shipped model the game
parents to the hero (gearmodels.pick -> KayKit / dungeon pack, CC0), tinted up the same tier ladder
(showcase.TIER_METAL), worn the same way (showcase.wear_for), with the same lit collar at tier 3+
and seam at tier 5 (gearmodels.ornament). So the icon and the worn model are one object.

  assets/icons/weapons/<key>.png        256px transparent
  renders/art/icons/_weapons_<fam>.png  labelled contact sheet per family
  renders/art/icons/_weapons_report.json

Every PNG is re-opened: opaque pixel floor AND an empty border (alpha) are asserted; the run exits
non-zero naming the file if either fails.
"""
import os, sys, json, math, argparse
import bpy
import numpy as np
from mathutils import Vector, Matrix

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import lordlib as L                      # noqa: E402
import gearmodels as GM                  # noqa: E402
import showcase as SC                    # noqa: E402
from lordgen import (purge, set_engine, world_bounds, read_png, write_png,
                     box2, draw_text)    # noqa: E402

ap = argparse.ArgumentParser()
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ap.add_argument("--repo", required=True)
ap.add_argument("--limit", type=int, default=0)
ap.add_argument("--only", default="")
ap.add_argument("--res", type=int, default=256)
ap.add_argument("--kind", default="weapons")
ap.add_argument("--fam", default="")
args = ap.parse_args(argv)

VIEW = Vector((0.10, -1.0, 0.22)).normalized()
ARM = args.kind == "armour"
FAMS = ["robe", "light", "heavy"] if ARM else ["blade", "axe", "arcane", "ranged", "open"]
TAG = "armour" if ARM else "weapons"


def records(repo):
    d = json.load(open(os.path.join(repo, "data", "items.json"), encoding="utf-8"))
    out = []
    if ARM:
        for k, v in d["equipment"]["armour"].items():
            out.append(dict(key=k, name=v["name"], family=v["cut"], cut=v["cut"], tier=int(v["tier"]),
                            rarity=v.get("rarity", "")))
        return out
    for k, v in d["equipment"]["weapons"].items():
        out.append(dict(key=k, name=v["name"], family=v["family"], tier=int(v["tier"]),
                        rarity=v.get("rarity", "")))
    return out


def fist(r, tier, mats):
    """Wraps and knuckles are not a staff. A bound forearm and fist: cloth turns round the wrist,
    brass studs along the knuckles for the Knuckles, a lit stitch ring from tier 3 (runed/cold)."""
    objs = []
    n = r["name"].lower()
    knuck = "knuckle" in n
    pts = [Vector((0, 0, 0.02 + 0.40 * i / 6.0)) for i in range(7)]
    v, f = L.tube(pts, [0.062, 0.066, 0.070, 0.074, 0.080, 0.088, 0.092], 12, caps=True)
    objs.append(L.make("Fist_arm", v, f, mats['cloth']))
    for k in range(5):
        z = 0.06 + 0.075 * k
        ring = [Vector((0.082 * math.cos(math.tau * i / 14.0), 0.082 * math.sin(math.tau * i / 14.0), z))
                for i in range(15)]
        rv, rf = L.tube(ring, 0.014, 6, caps=False)
        objs.append(L.make("Fist_wrap%d" % k, rv, rf, mats['dark'] if k % 2 else mats['trim']))
    v, f = L.sphere(0.115, 0.100, 0.095, 16, 10)
    v = L.xform(v, (0, 0, 0.50))
    objs.append(L.make("Fist_hand", v, f, mats['cloth'] if not knuck else mats['metal']))
    for k in range(4):
        x = -0.066 + 0.044 * k
        v, f = L.sphere(0.024, 0.024, 0.024, 8, 6)
        v = L.xform(v, (x, -0.085, 0.58))
        objs.append(L.make("Fist_knuckle%d" % k, v, f, mats['metal'] if knuck else mats['trim']))
    if tier >= 3:
        ring = [Vector((0.090 * math.cos(math.tau * i / 14.0), 0.090 * math.sin(math.tau * i / 14.0), 0.40))
                for i in range(15)]
        rv, rf = L.tube(ring, 0.010, 6, caps=False)
        objs.append(L.make("Fist_glow", rv, rf, mats['glow']))
    return objs


def _sq(v, ky=0.62):
    """Torso rings are round; a chest is wider than it is deep."""
    return [Vector((p.x, p.y * ky, p.z)) for p in v]


def _ring(rad, z, ky=0.62, n=16):
    return [Vector((rad * math.cos(math.tau * i / n), rad * ky * math.sin(math.tau * i / n), z)) for i in range(n + 1)]


def _cloth_colour(n, leather, h):
    """The colour of the GARMENT comes from its name first (a Black Mourning Robe is black, an Undyed
    Linen Wrap is undyed) and from its own key second, so eight tier-0/1 jerkins are not one jerkin."""
    table = [(("black", "mourning", "necro"), (0.035, 0.035, 0.04)),
             (("dragonsilk",), (0.38, 0.07, 0.09)),
             (("seamwoven", "seam"), (0.60, 0.56, 0.60)),
             (("rune", "ward"), (0.15, 0.19, 0.33)),
             (("bramble", "moss"), (0.12, 0.21, 0.08)),
             (("motley",), (0.42, 0.11, 0.08)),
             (("emberleather", "ember"), (0.42, 0.15, 0.06)),
             (("wyrmhide",), (0.11, 0.22, 0.20)),
             (("vestment", "parish", "guild"), (0.56, 0.54, 0.48)),
             (("linen", "undyed", "plain", "reed", "habit", "scribe"), (0.50, 0.45, 0.34)),
             (("tanner",), (0.40, 0.26, 0.14)),
             (("ford",), (0.22, 0.20, 0.14)),
             (("hide", "scraps"), (0.30, 0.22, 0.15)),
             (("patchwork", "patch"), (0.27, 0.23, 0.17)),
             (("dark wool", "wool"), (0.10, 0.10, 0.12)),
             (("fencing", "waistcoat"), (0.55, 0.52, 0.45)),
             (("mossy", "hunting"), (0.16, 0.22, 0.11)),
             (("wall-duty", "warden"), (0.18, 0.22, 0.20)),
             (("gambeson", "padded", "patched"), (0.46, 0.42, 0.33)),
             (("squire", "tabard"), (0.40, 0.38, 0.34)),
             (("apprentice", "threadbare"), (0.30, 0.27, 0.22))]
    for words, col in table:
        if any(w in n for w in words):
            return col
    pal = [(0.23, 0.14, 0.085), (0.30, 0.20, 0.12), (0.17, 0.12, 0.09), (0.25, 0.21, 0.12), (0.12, 0.09, 0.07)] \
        if leather else [(0.42, 0.36, 0.26), (0.34, 0.38, 0.40), (0.30, 0.22, 0.17), (0.20, 0.26, 0.18), (0.40, 0.30, 0.20)]
    return pal[h % len(pal)]


def armour_icon(r, tier, mats):
    """A garment on no body: the silhouette of the CUT (robe / light / heavy), the material of the NAME
    (cloth, leather, mail/plate), the colour of the TIER (showcase ladder), and the wear of the tier.
    Studs for a brigandine, quilting for a gambeson, rings for mail, a lit hem from tier 3, a lit
    seam from tier 5 - the same dials the worn armour turns."""
    n = r["name"].lower()
    cut = r["cut"]
    h = GM.ihash(r["key"])
    metal = any(w in n for w in ("plate", "hauberk", "mail", "brigandine"))
    leather = (not metal) and any(w in n for w in ("jerkin", "leather", "hide", "coat", "waistcoat", "tabard", "cloak", "wrap"))
    if metal:
        tintm = (0.80 + 0.30 * (((h >> 4) % 5) / 4.0),) * 3
        for words, tc in ((("dragontooth",), (1.0, 0.92, 0.74)), (("ferryman",), (0.52, 0.60, 0.80)),
                          (("bellwright",), (0.86, 0.68, 0.46)), (("militia",), (0.60, 0.62, 0.64)),
                          (("ward",), (0.66, 0.76, 0.94)), (("wall",), (0.74, 0.74, 0.70)),
                          (("scarwoven",), (1.0, 0.88, 0.94)), (("brigandine",), (0.70, 0.62, 0.52))):
            if any(w in n for w in words):
                tintm = tc
                break
        mc = SC.worn(tuple(min(1.0, SC.TIER_METAL[tier][i] * tintm[i] * 1.0) for i in range(3)),
                     SC.wear_for(tier, ((h % 7) - 3) / 24.0))
        body = L.mat_solid("A_body_" + r["key"], mc, 0.36, 0.85)
    else:
        col = _cloth_colour(n, leather, h)
        body = L.mat_solid("A_body_" + r["key"], SC.worn(col, SC.wear_for(tier, ((h % 7) - 3) / 24.0)), 0.82, 0.02)
    objs = []
    if cut == "robe":
        prof = [(0.00, 0.33), (0.18, 0.30), (0.40, 0.23), (0.58, 0.17), (0.74, 0.20), (0.90, 0.17), (0.98, 0.095)]
    elif cut == "light":
        prof = [(0.20, 0.215), (0.36, 0.195), (0.50, 0.175), (0.66, 0.205), (0.80, 0.19), (0.88, 0.10)]
    else:
        prof = [(0.18, 0.235), (0.34, 0.205), (0.50, 0.19), (0.68, 0.235), (0.82, 0.215), (0.90, 0.11)]
    pts = [Vector((0, 0, z)) for z, _ in prof]
    v, f = L.tube(pts, [q for _, q in prof], 18, caps=False)
    objs.append(L.make("A_body", _sq(v), f, body))
    z0, z1 = prof[0][0], prof[-1][0]
    # sleeves
    sl = {"robe": (0.34, 0.058, 0.044, 0.40), "light": (0.20, 0.052, 0.046, 0.26), "heavy": (0.22, 0.060, 0.052, 0.30)}[cut]
    for sgn in (-1, 1):
        top = Vector((sgn * (prof[-2][1] + 0.01), 0.0, prof[-2][0] - 0.02))
        end = top + Vector((sgn * sl[3] * 0.55, 0.0, -sl[3] * 0.85))
        mid = (top + end) * 0.5
        v, f = L.tube([top, mid, end], [sl[1], (sl[1] + sl[2]) / 2, sl[2] * (1.15 if cut == "robe" else 1.0)], 10, caps=False)
        objs.append(L.make("A_sleeve%d" % sgn, v, f, body if cut != "heavy" or not metal else mats['cloth']))
    # belt / waist band
    wz = prof[2][0] if cut != "robe" else prof[3][0]
    wr = prof[2][1] if cut != "robe" else prof[3][1]
    v, f = L.tube(_ring(wr * 1.04, wz), 0.020, 6, caps=False)
    objs.append(L.make("A_belt", _sq(v), f, mats['dark']))
    v, f = L.box(0.045, 0.014, 0.04)
    objs.append(L.make("A_buckle", L.xform(v, (0, -wr * 0.62 * 1.06, wz)), f, mats['trim']))
    # hem trim
    v, f = L.tube(_ring(prof[0][1] * 1.02, z0 + 0.012), 0.016, 6, caps=False)
    objs.append(L.make("A_hem", _sq(v), f, mats['trim']))
    # neck
    v, f = L.tube(_ring(prof[-1][1] * 1.12, z1), 0.022, 6, caps=False)
    objs.append(L.make("A_neck", _sq(v, 0.9), f, mats['trim'] if cut != "heavy" else mats['metal']))
    # per-material dress
    if "stud" in n or "brigandine" in n:
        for row in range(4):
            for col in range(7):
                x = -0.105 + 0.035 * col
                z = prof[2][0] + 0.05 + 0.045 * row
                v, f = L.sphere(0.011, 0.008, 0.011, 6, 4)
                objs.append(L.make("A_stud", L.xform(v, (x, -0.108, z)), f, mats['trim']))
    elif any(w in n for w in ("gambeson", "padded", "habit")) or r["tier"] == 0 and cut == "heavy":
        for k in range(5):
            z = prof[0][0] + 0.07 + 0.11 * k
            rr = float(np.interp(z, [p[0] for p in prof], [p[1] for p in prof]))
            v, f = L.tube(_ring(rr * 1.01, z), 0.008, 5, caps=False)
            objs.append(L.make("A_quilt%d" % k, _sq(v), f, mats['dark']))
    elif metal and cut == "heavy":
        for k in range(7):
            z = prof[0][0] + 0.05 + 0.10 * k
            rr = float(np.interp(z, [p[0] for p in prof], [p[1] for p in prof]))
            v, f = L.tube(_ring(rr * 1.012, z), 0.007, 5, caps=False)
            objs.append(L.make("A_ring%d" % k, _sq(v), f, mats['trim'] if "plate" in n else mats['dark']))
    if cut == "heavy":
        for sgn in (-1, 1):
            v, f = L.sphere(0.115, 0.105, 0.065, 14, 8)
            sx = sgn * (prof[-2][1] + 0.035)
            objs.append(L.make("A_pauldron%d" % sgn, L.xform(v, (sx, 0, prof[-2][0] + 0.005)), f,
                               mats['metal'] if metal else mats['leather']))
    if cut == "light" and not metal:
        v, f = L.tube([Vector((0, -0.118, prof[1][0] + 0.02 * k)) for k in range(8)], 0.009, 5, caps=False)
        objs.append(L.make("A_lace", v, f, mats['dark']))
    if cut == "robe":
        v, f = L.tube(_ring(prof[4][1] * 1.02, prof[4][0] - 0.05), 0.030, 6, caps=False)
        objs.append(L.make("A_sash", _sq(v), f, mats['trim']))
    if metal and "brigandine" not in n:
        v, f = L.box(0.060 + 0.020 * (h % 3), 0.012, 0.090)
        objs.append(L.make("A_emblem", L.xform(v, (0, -prof[3][1] * 0.62 - 0.004, prof[3][0] + 0.02)), f, mats['trim']))
        if any(w in n for w in ("wall", "ward", "ferryman")):
            v, f = L.box(0.22, 0.012, 0.022)
            objs.append(L.make("A_chestbar", L.xform(v, (0, -prof[3][1] * 0.62 - 0.003, prof[3][0] - 0.07)), f, mats['trim']))
    # name-keyed dress: what makes it THIS garment
    fy = -prof[3][1] * 0.62 - 0.004
    ztop = prof[-2][0]
    if any(w in n for w in ("patch", "scraps", "motley", "bramble", "mossy", "threadbare")):
        alt = [mats['dark'], mats['trim'], mats['cloth']]
        for k in range(7):
            x = -0.12 + 0.04 * ((h >> (k * 2)) % 7)
            z = z0 + 0.12 + (ztop - z0 - 0.2) * (((h >> (k + 3)) % 9) / 8.0)
            v, f = L.box(0.050, 0.012, 0.045)
            objs.append(L.make("A_patch%d" % k, L.xform(v, (x, fy, z)), f, alt[k % 3]))
    if any(w in n for w in ("cloak", "bramble", "patchwork", "hood")):
        v, f = L.sphere(0.095, 0.080, 0.085, 12, 8)
        objs.append(L.make("A_hood", L.xform(v, (0, 0.045, z1 + 0.005)), f, body))
    if any(w in n for w in ("wrap", "tabard", "squire")):
        for sgn in (-1, 1):
            v, f = L.tube([Vector((sgn * 0.13, fy, ztop - 0.02)), Vector((-sgn * 0.13, fy, z0 + 0.22))], 0.011, 5, caps=False)
            objs.append(L.make("A_strap%d" % sgn, v, f, mats['trim']))
    if any(w in n for w in ("vestment", "parish", "guild")):
        v, f = L.box(0.020, 0.012, 0.36)
        objs.append(L.make("A_crossv", L.xform(v, (0, fy, z0 + 0.60)), f, mats['trim']))
        v, f = L.box(0.140, 0.012, 0.020)
        objs.append(L.make("A_crossh", L.xform(v, (0, fy, z0 + 0.72)), f, mats['trim']))
    if any(w in n for w in ("waistcoat", "fencing", "motley", "jerkin")):
        for k in range(5):
            v, f = L.sphere(0.012, 0.008, 0.012, 6, 4)
            objs.append(L.make("A_button%d" % k, L.xform(v, (0.012, fy - 0.004, z0 + 0.16 + 0.095 * k)), f, mats['trim']))
    if tier >= 3:
        v, f = L.tube(_ring(prof[0][1] * 1.03, z0 + 0.045), 0.010, 6, caps=False)
        objs.append(L.make("A_glowhem", _sq(v), f, mats['glow']))
    if tier >= 5:
        pts2 = [Vector(((0.018 if k % 2 else -0.018), -0.126 * (0.85 + 0.05 * (k % 2)), z0 + 0.06 + (z1 - z0 - 0.12) * k / 8.0)) for k in range(9)]
        v, f = L.tube(pts2, 0.008, 5, caps=False)
        objs.append(L.make("A_seam", v, f, mats['glow']))
    return objs


def seat_bands(mobjs, orn):
    """gearmodels.ornament centres its grip bands on the BOUNDING BOX, and a hatchet's head makes that box
    wide - so on a first pass the rings floated in the air beside the haft. Seat each band on the model's
    OWN cross-section at that height: centre = mean of the vertices there, radius = their median distance."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for ob in mobjs:
        me = ob.evaluated_get(dg).to_mesh()
        pts += [ob.matrix_world @ v.co for v in me.vertices]
        ob.evaluated_get(dg).to_mesh_clear()
    keep = []
    if not pts:
        return list(orn)
    for ob in orn:
        if not (ob.name.startswith("Model_band") or ob.name.startswith("Model_collar")):
            keep.append(ob)
            continue
        z = ob.location.z
        # the model is authored about its grip: only the vertices near that axis are the HAFT (a hatchet's
        # head is the other side of the picture and would drag the centre off the wood)
        sl = [p for p in pts if abs(p.z - z) < 0.03 and math.hypot(p.x, p.y) < 0.10]
        if len(sl) < 6:
            bpy.data.objects.remove(ob, do_unlink=True)
            continue
        keep.append(ob)
        mx = sum(p.x for p in sl) / len(sl)
        my = sum(p.y for p in sl) / len(sl)
        ds = sorted(math.hypot(p.x - mx, p.y - my) for p in sl)
        rad = max(0.018, ds[len(ds) // 2] * 1.12)
        lv = [v.co for v in ob.data.vertices]
        r0 = max(0.02, max(math.hypot(v.x, v.y) for v in lv))
        k = max(0.3, min(1.6, rad / r0))
        ob.scale = (k, k, 1.0)
        ob.location = (mx, my, z)
    bpy.context.view_layer.update()
    return keep


def orient(objs, family):
    """Icon pose: the long axis up and to the right, the way a weapon is drawn on a menu.
    The pack models are authored about the grip with the blade along +Z; a crossbow lies along Y
    (pointing at the camera) and a bow along X, so those are turned to read from the front."""
    mn, mx = GM.bounds(objs)
    sx, sy, sz = mx.x - mn.x, mx.y - mn.y, mx.z - mn.z
    c = (mn + mx) * 0.5
    for ob in objs:
        ob.location -= c
    bpy.context.view_layer.update()
    if sy > sz * 1.05 and sy >= sx:
        M = Matrix.Rotation(math.radians(90), 4, 'Z')
        for ob in objs:
            ob.matrix_world = M @ ob.matrix_world
        bpy.context.view_layer.update()
        sx, sy = sy, sx
    flat = sz < 0.35 * max(sx, sy)
    if flat:
        # a bow lies flat along X and a crossbow flat along X after the turn: edge-on they are slivers.
        # Tip the top face toward the camera (bow almost fully, crossbow to a three-quarter).
        tip = 82 if family.startswith("bow") else 62
        M = Matrix.Rotation(math.radians(tip), 4, 'X')
        for ob in objs:
            ob.matrix_world = M @ ob.matrix_world
        bpy.context.view_layer.update()
        mn, mx = GM.bounds(objs)
        sx, sz = mx.x - mn.x, mx.z - mn.z
    if sz >= sx * 1.05:
        ang = math.radians(38)
    else:
        ang = math.radians(-8)
    M = Matrix.Rotation(ang, 4, 'Y')
    for ob in objs:
        ob.matrix_world = M @ ob.matrix_world
    bpy.context.view_layer.update()


def render_one(r, outdir, res):
    purge()
    if ARM:
        pack, stem, tier = "procedural", "garment_" + r["cut"], max(0, min(5, r["tier"]))
    else:
        pack, stem = GM.pick(r["family"], r["name"], r["tier"], r["key"])
        tier = max(1, min(5, r["tier"]))
    h = GM.ihash(r["key"])
    wear = SC.wear_for(tier, ((h % 7) - 3) / 24.0)
    mats = SC.materials(tier, wear, tag="_i_" + r["key"])
    procedural = r["family"] == "open" and any(w in r["name"].lower() for w in ("wraps", "knuckle"))
    if ARM:
        procedural = True
        mobjs = armour_icon(r, tier, mats)
    elif procedural:
        pack, stem = "procedural", "fist"
        mobjs = fist(r, tier, mats)
    else:
        mobjs = GM.load(args.repo, pack, stem, r["key"])
    if not mobjs:
        raise RuntimeError("model missing: %s/%s" % (pack, stem))
    tint_rgb = SC.worn(tuple(0.45 + 0.55 * c for c in SC.TIER_METAL[tier]), wear)
    if procedural:
        orn = []
    else:
        GM.tint(mobjs, tint_rgb, "i_" + r["key"], 0.42 + 0.34 * wear)
        orn = GM.ornament(mobjs, tier, mats, "i_" + r["key"], key=r["key"])
        if stem.startswith(("bow", "crossbow")):
            # seen face-on, a grip band on a flat bow is a hoop floating in the picture
            for ob in orn:
                bpy.data.objects.remove(ob, do_unlink=True)
            orn = []
        else:
            orn = seat_bands(mobjs, orn)
    objs = mobjs + orn
    if not ARM:
        orient(objs, stem)

    scene = bpy.context.scene
    set_engine(scene)
    scene.render.resolution_x = scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    if scene.world is None:
        scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = next((n for n in scene.world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs['Color'].default_value = (0.10, 0.11, 0.13, 1.0)
        bg.inputs['Strength'].default_value = 1.0

    mn, mx, pts = world_bounds(objs)
    center = (mn + mx) / 2.0
    radius = max(0.15, (mx - mn).length / 2.0)
    for nm, d, e, col in (("k", (0.7, -1.0, 0.8), 3.0, (1.0, 0.98, 0.94)),
                          ("f", (-0.9, -0.5, 0.2), 1.3, (0.74, 0.80, 1.0)),
                          ("r", (0.0, 0.9, 0.5), 1.8, (1.0, 0.92, 0.80))):
        li = bpy.data.lights.new(nm, type='SUN')
        li.energy, li.color = e, col
        ob = bpy.data.objects.new(nm, li)
        bpy.context.collection.objects.link(ob)
        ob.rotation_euler = Vector(d).normalized().to_track_quat('Z', 'Y').to_euler()

    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = 'ORTHO'
    cam = bpy.data.objects.new("cam", cam_d)
    bpy.context.collection.objects.link(cam)
    scene.camera = cam
    dist = radius * 4.0 + 2.0
    cam.location = center + VIEW * dist
    cam.rotation_euler = VIEW.to_track_quat('Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    mw = cam.matrix_world
    right = (mw.to_3x3() @ Vector((1, 0, 0))).normalized()
    up = (mw.to_3x3() @ Vector((0, 1, 0))).normalized()
    fwd = (mw.to_3x3() @ Vector((0, 0, -1))).normalized()
    wide = max(abs((p - center).dot(right)) for p in pts) * 2.0
    tall = max(abs((p - center).dot(up)) for p in pts) * 2.0
    depth = [(p - cam.location).dot(fwd) for p in pts]
    cam_d.ortho_scale = max(wide, tall) * 1.16
    cam_d.clip_start = max(0.01, min(depth) - radius * 0.5)
    cam_d.clip_end = max(depth) + radius * 2.0 + 5.0
    path = os.path.join(outdir, "%s.png" % r["key"])
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return dict(model="%s/%s" % (pack.replace("\\", "/"), stem), tier=tier, wear=round(wear, 3))


def main():
    recs = records(args.repo)
    if args.fam:
        recs = [r for r in recs if r["family"] == args.fam]
    if args.only:
        want = set(args.only.split(","))
        recs = [r for r in recs if r["key"] in want]
    if args.limit:
        by, keep = {}, []
        for r in recs:
            if by.get(r["family"], 0) < args.limit:
                keep.append(r)
                by[r["family"]] = by.get(r["family"], 0) + 1
        recs = keep
    root = os.path.join(args.repo, "assets", "icons", TAG)
    sheets = os.path.join(args.repo, "renders", "art", "icons")
    os.makedirs(root, exist_ok=True)
    os.makedirs(sheets, exist_ok=True)
    report = dict(ok=True, n=0, errors=[], failures=[], index={})
    for r in recs:
        try:
            info = render_one(r, root, args.res)
            report["index"][r["key"]] = dict(name=r["name"], family=r["family"], **info)
            report["n"] += 1
        except Exception:
            import traceback
            report["ok"] = False
            report["errors"].append("%s: %s" % (r["key"], traceback.format_exc()[-300:]))
    purge()
    for fam in FAMS:
        fr = sorted([r for r in recs if r["family"] == fam], key=lambda r: (r["tier"], r["key"]))
        if not fr:
            continue
        cell = args.res // 2
        cols = 8
        rows = int(math.ceil(len(fr) / float(cols)))
        lab = 20
        sheet = np.zeros((rows * (cell + lab) + 26, cols * cell, 4), dtype=np.float32)
        sheet[..., 0:3] = np.array((0.07, 0.075, 0.09))
        sheet[..., 3] = 1.0
        draw_text(sheet, "%s  %d %s  (sorted by tier)" % (fam, len(fr), TAG.upper()), 8, 7, 2, (0.88, 0.82, 0.68))
        for i, r in enumerate(fr):
            p = os.path.join(root, "%s.png" % r["key"])
            if not os.path.isfile(p):
                report["failures"].append([r["key"], "missing"])
                continue
            a = read_png(p)
            frac = float((a[..., 3] > 0.02).sum()) / a[..., 3].size
            if frac < 0.03:
                report["failures"].append([r["key"], "blank/faint: %.3f of frame opaque" % frac])
            edge = float(max(a[0, :, 3].max(), a[-1, :, 3].max(), a[:, 0, 3].max(), a[:, -1, 3].max()))
            if edge > 0.02:
                report["failures"].append([r["key"], "touches frame border: alpha %.2f" % edge])
            if r["key"] in report["index"]:
                report["index"][r["key"]]["opaque_frac"] = round(frac, 4)
                report["index"][r["key"]]["border_alpha"] = round(edge, 3)
            a = box2(a)
            cx, cy = (i % cols) * cell, (i // cols) * (cell + lab) + 26
            al = a[..., 3:4]
            dst = sheet[cy:cy + cell, cx:cx + cell, 0:3]
            sheet[cy:cy + cell, cx:cx + cell, 0:3] = a[..., 0:3] * al + dst * (1.0 - al)
            draw_text(sheet, ("T%d " % r["tier"] + r["key"][2:])[:15], cx + 3, cy + cell + 5, 1, (0.62, 0.60, 0.54))
        write_png(os.path.join(sheets, "_%s_%s.png" % (TAG, fam)), sheet)
    if report["failures"]:
        report["ok"] = False
    json.dump(report, open(os.path.join(sheets, "_%s_report%s.json" % (TAG, ("_" + args.fam) if args.fam else "")), "w"), indent=1)
    print("GEARICONS " + json.dumps(dict(ok=report["ok"], n=report["n"],
          failures=report["failures"][:8], errors=report["errors"][:3])))
    if not report["ok"]:
        sys.exit(2)


main()
