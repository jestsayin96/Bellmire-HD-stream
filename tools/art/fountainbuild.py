"""fountainbuild - STAGE 5 OF THE WELL -> FOUNTAIN LADDER: "The Fountain of the Square" (level 12).

  blender -b -noaudio -P tools/art/townbuildgen.py -- --repo <repo> --mod fountainbuild --tag _fountain

1 Dec 2026, ~13:00 CT. Art lane. WHAT I CHECKED FOR FIRST:
  data/lore_lines.json town_buildings.well_to_fountain has FIVE stages (Well L1, Stone Well L3, Pump Well L6,
  Basin L9, Fountain of the Square L12). assets/buildings holds three well meshes, and town.gd's
  _show_well_tier caps the lookup at mini(ib, 3). So level 12's "carved stone fountain, tiered, with water
  falling and a paved ring of benches" shows the SAME mesh as the Basin - and neither mesh has a paved ring
  or a bench. This module is the missing last stage. Nothing shipped is edited: well_t3 is called, not changed.

WEAR: t3 is the cut-stone fountain. t4 is what the town pays for AFTER it - the square is PAVED round it, there
are benches for the folk who stand and watch it run, the plaque is lettered in bronze, and the water throws
higher and falls on all sides. Same dressed stone, same bronze, one pivot (centre, ground, z=0).
GROWTH is free: a fountain of the square is wider than a basin, and that is the item.
"""
import math, random
import lordlib as L
from lords import Parts, aim
import townbuild as TB

TAU = math.pi * 2.0
PAL = {1: TB.PAL[1], 2: TB.PAL[2], 3: TB.PAL[3], 4: dict(TB.PAL[3])}


def well_t4():
    P = TB.well_t3()                       # the cut-stone fountain, unchanged, is the centre
    rng = random.Random(41)
    # the paving: a low disc, then two rings of laid slabs, alternate pale and dark so the courses read
    P.add(L.cone(2.22, 2.24, 0.05, 48), 'stone2', loc=(0, 0, 0.0))
    for ring, n, r in ((0, 12, 1.58), (1, 20, 1.98)):
        for i in range(n):
            th = TAU * i / n + (0.0 if ring == 0 else TAU / 40.0)
            P.add(L.box(0.58 if ring == 0 else 0.62, 0.42, 0.014), 'stone' if (i + ring) % 2 == 0 else 'stone2',
                  loc=(r * math.cos(th), r * math.sin(th), 0.055), rot=(0, 0, th + math.pi / 2))
    # four benches on the diagonals: stone ends, a timber seat at hip height (hips 0.3916)
    for k in range(4):
        th = math.pi / 4.0 + k * math.pi / 2.0 + math.pi / 4.0 * 0.0
        th = k * math.pi / 2.0 + math.pi / 4.0
        c, s = math.cos(th), math.sin(th)
        rr = 1.80
        tx, ty = -s, c
        for d in (-0.40, 0.40):
            P.add(L.box(0.12, 0.30, 0.34), 'stone', loc=(rr * c + d * tx, rr * s + d * ty, 0.22),
                  rot=(0, 0, th + math.pi / 2))
        P.add(L.box(1.10, 0.34, 0.06), 'wood', loc=(rr * c, rr * s, 0.42), rot=(0, 0, th + math.pi / 2))
    # the plaque on a plinth, on the front axis: MEASURE THE GRAIN. COUNT THE FLASKS. KEEP THE DOOR.
    P.add(L.box(0.86, 0.36, 0.28), 'stone', loc=(0.0, -1.80, 0.19))
    P.add(L.box(0.74, 0.07, 0.34), 'iron', loc=(0.0, -1.78, 0.50), rot=(-0.38, 0.0, 0.0))   # bronze plate
    for i in range(3):                                                                         # three lettered lines
        P.add(L.box(0.56 - i * 0.05, 0.012, 0.025), 'stone2', loc=(0.0, -1.815 - 0.0, 0.57 - i * 0.075),
              rot=(-0.38, 0.0, 0.0))
    # the water throws higher: a jet from the finial, and four more arcs off the upper bowl
    P.add(L.cone(0.034, 0.012, 0.55, 8), 'water', loc=(0, 0, 1.62))
    for i in range(4):
        th = TAU * i / 4
        c, s = math.cos(th), math.sin(th)
        arc = [(0.36 * c, 0.36 * s, 1.24), (0.52 * c, 0.52 * s, 1.08), (0.64 * c, 0.64 * s, 0.70), (0.68 * c, 0.68 * s, 0.40)]
        P.raw(L.tube(arc, [0.020, 0.018, 0.016, 0.014], 7), 'water')
    return P


ORDER = ("well_t1", "well_t2", "well_t3", "well_t4")
BUILDERS = {"well_t1": TB.well_t1, "well_t2": TB.well_t2, "well_t3": TB.well_t3, "well_t4": well_t4}
CANON = dict(TB.CANON)
CANON["well_t4"] = ("The Fountain of the Square", 4, "Paved ring, four benches, lettered bronze plaque, the jet thrown higher.")
GROWTH = "free"
SHEET_TITLE = "BELLMIRE TOWN SQUARE - THE WELL, TIER 1 TO 4 (STAGE 5: THE FOUNTAIN OF THE SQUARE). ONE PIVOT, ONE CAMERA, ONE SCALE."
