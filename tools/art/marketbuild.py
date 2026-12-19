"""marketbuild - THE MARKET / SQUARE STAGED GROWTH LADDER. FOUR STAGES.

  blender -b -noaudio -P tools/art/townbuildgen.py -- --repo <repo> \
      --mod marketbuild --tag market --rx 2800 --ry 900

28 Nov 2026, 18:3x CT. Art lane. The row (plan, TAKE THIS NEXT, ART :34,
17:58 CT): "renders/art/town/ carries a three-tier sheet for hall, inn and
barracks, and the well has its own at the top level - the MARKET / SQUARE
staged growth has none. town_tiers.gd already reads a market_growth staged
pool and the chat bot already prints from it, so the words and the clock
exist and the bodies do not."

*** IT IS FOUR STAGES, NOT THREE, AND I READ THAT OFF CONTENT'S FILE. ***
`data/lore_lines.json` -> `town_buildings.market_growth.stages`, read this run
off origin/laptop, carries levels 1 / 4 / 8 / 12 with STALL COUNTS 3 / 8 / 16 /
28 and a `see` line each. Every other ladder in this house is three tiers and
writing a three-column market would have quietly dropped content's level-12
stage on the floor. The stall counts below are CONTENT'S NUMBERS, not mine, and
they are what the bodies are built to:
  1 "Rope and Trestles"    3 stalls  "A few bare stalls on a green."
  2 "Awnings"              8 stalls  "Cloth awnings in red and ochre, a price
                                      board, a scale."
  3 "The Cobbled Market"  16 stalls  "A cobbled square, lanes between rows, a
                                      second crier's step."
  4 "The Market District" 28 stalls  "Shopfronts, a covered hall, stalls in
                                      rows and a caravan yard."

*** WEAR IS THE SPEC (Mr. E, art rule 2). *** Every difference between these
four is a CONDITION difference driven by the stage, authored off ONE stall unit
and ONE footprint rule - not four unrelated props. Stage 1 is barked poles,
lashed rope and a warped plank on crossed sticks; stage 4 is dressed kerb, a
covered hall, shutters and a painted trim. The progression reads by DENSITY
AND FOOTPRINT, which is why the gate is called with growth="free": stage 1
(poles 2.30 m) and stage 2 (awning 2.35 m) are the SAME HEIGHT on purpose - a
market does not grow upward until it roofs itself, and a monotonic-height rule
would fire on the good sheet exactly the way it would on the well.

PLAINNESS IS THE VOICE (art rule 1). A trestle is a plank on two crossed
sticks because that is what it is FOR. No pennants, no carving.

*** SIZED AGAINST THE BODY, AND THE AWNINGS ARE WHERE THAT BIT ME. ***
The KayKit adventurer is extremely chibi: bones foot 0.1452 / hips 0.3916 /
chest 0.9586 / head 1.2274, but the HELMET MESH REACHES 2.453, so the figure
STANDS 2.45. Those two numbers do different jobs and mixing them is the fault:
  - a COUNTER is leaned on, so it comes off the hips: 0.52, the same number the
    well's tier-2 coping uses, and the goods on it sit at hand height.
  - anything the figure WALKS UNDER must clear 2.45, not 1.23. My first draft
    put stage 2's awning eave at 1.55 "clear of the head bone" and it would
    have been through the helmet of anyone standing at the stall. Stage 2 and 3
    are therefore LEAN-TOS AND STALL ROOFS, over the stall only, with the
    customer standing in front of them; stage 4's covered hall is the one thing
    here that is genuinely walked under and its eave is at 3.00.

PIVOT CONTRACT - the same one the well ships and the whole wiring story: all
four stages share ONE pivot, the centre of the footprint at ground level,
z = 0. The game build swaps the mesh at a single unmoved spawn point. The
footprint GROWS around that pivot (4.4 -> 7.0 -> 10.5 -> 13.0 m across), so a
spawn point placed for stage 1 does not move when the district arrives.

WHY AUTHORED AND NOT TAKEN FROM A PACK - MEASURED FIRST, THEN DECIDED:
  - `assets/props/Stall_Empty.gltf` and `Stall_Cart_Empty.gltf` DO exist and
    they are cleared. They are single finished stalls at one condition, which
    is the one thing a wear ladder cannot use: the whole item is that stage 1
    and stage 4 are the same stall in different repair. They stay the right
    answer for dressing the town with individual props and the game build
    should keep using them for that; they are not a staged ladder.
  - Kenney Fantasy Town Kit 2.0 (CC0, ASSET_SOURCES line 803) is cleared and
    its `fountain-*` pieces were already rejected ON READ for the well as 2 m
    floor tiles. Its stall and market pieces are on the same 2 m grid and would
    bring the same scale fight into a 13 m district.
  Everything in this file is procedural bmesh and therefore original.
"""
import math, random
import os as _os

import lordlib as L
from lords import Parts, aim

# SIGNATURE PASS (1 Dec 2026): what a market is FOR - fixing what a thing weighs - worn by stage.
# MARKET_SIG=0 builds the old meshes (for the gate's with/without compare).
SIG = _os.environ.get("MARKET_SIG", "1") != "0"

TAU = math.pi * 2.0

# ---------------------------------------------------------------- the palette
# Slots are shared across stages so the four read as one family; the WEAR lives
# in the colour as well as the geometry. `cloth_a`/`cloth_b` are new slots -
# the well had no cloth - and stage 1 HAS NO CLOTH AT ALL, which is half of why
# it reads poor. These are sRGB swatches and go through L.srgb at the call
# site, because the Principled Base Color socket is LINEAR: handing it sRGB is
# the fault that put the whole town square two stops light on 28 Nov.
PAL = {
    1: {'stone': L.srgb(0.33, 0.31, 0.27), 'stone2': L.srgb(0.28, 0.26, 0.23),
        'wood':  L.srgb(0.38, 0.34, 0.27), 'iron': L.srgb(0.20, 0.19, 0.18),
        'rope':  L.srgb(0.52, 0.46, 0.33), 'trim': L.srgb(0.30, 0.27, 0.22),
        'cloth_a': L.srgb(0.42, 0.38, 0.31), 'cloth_b': L.srgb(0.38, 0.35, 0.30),
        'goods': L.srgb(0.36, 0.30, 0.20)},
    2: {'stone': L.srgb(0.44, 0.42, 0.38), 'stone2': L.srgb(0.38, 0.36, 0.33),
        'wood':  L.srgb(0.44, 0.33, 0.20), 'iron': L.srgb(0.15, 0.15, 0.16),
        'rope':  L.srgb(0.44, 0.37, 0.27), 'trim': L.srgb(0.33, 0.22, 0.13),
        'cloth_a': L.srgb(0.52, 0.22, 0.16), 'cloth_b': L.srgb(0.56, 0.40, 0.16),
        'goods': L.srgb(0.44, 0.36, 0.22)},
    3: {'stone': L.srgb(0.56, 0.54, 0.49), 'stone2': L.srgb(0.48, 0.46, 0.42),
        'wood':  L.srgb(0.50, 0.37, 0.21), 'iron': L.srgb(0.22, 0.22, 0.24),
        'rope':  L.srgb(0.46, 0.38, 0.28), 'trim': L.srgb(0.40, 0.27, 0.14),
        'cloth_a': L.srgb(0.64, 0.24, 0.17), 'cloth_b': L.srgb(0.68, 0.48, 0.17),
        'goods': L.srgb(0.50, 0.41, 0.25)},
    4: {'stone': L.srgb(0.68, 0.66, 0.60), 'stone2': L.srgb(0.60, 0.58, 0.53),
        'wood':  L.srgb(0.56, 0.41, 0.23), 'iron': L.srgb(0.45, 0.32, 0.13),
        'rope':  L.srgb(0.46, 0.38, 0.28), 'trim': L.srgb(0.52, 0.37, 0.15),
        'cloth_a': L.srgb(0.70, 0.26, 0.18), 'cloth_b': L.srgb(0.74, 0.53, 0.19),
        'goods': L.srgb(0.54, 0.44, 0.27)},
}

# *** L.box IS CENTRED ON ITS ORIGIN AND L.cone IS NOT - ITS BASE IS AT z=0. ***
# lordlib.cone's own docstring says "base at z=0"; lordlib.box builds -h/2..+h/2.
# My first pass placed every cone at loc z = h/2 the way a box wants, and the
# first render reported it: stage 1 measured 3.4498 m TALL with base_dz_m 0.0,
# which is a 2.30 m pole floating 1.15 m off the ground, and stage 2 the same.
# The blank/border/subject gates were all GREEN over it - none of them asks
# "is it standing on the ground". The REPORTED DIMENSION caught it, so the
# cheapest gate in the file is printing the number and reading it.
COUNTER = 0.52          # hips 0.3916 - a counter a man leans on and lays out on
HELMET = 2.453          # NOTHING WALKED UNDER MAY SIT BELOW THIS
# footprint across x per stage; the pivot is the centre of it and does not move
SPAN = {1: (4.4, 3.0), 2: (7.0, 4.4), 3: (10.5, 6.6), 4: (13.0, 9.0)}
STALLS = {1: 3, 2: 8, 3: 16, 4: 28}      # CONTENT'S NUMBERS


# --------------------------------------------------------------- stall units
def _trestle(P, x, y, rng, jitter):
    """A plank on two crossed sticks. Stage 1's whole shop."""
    for s in (-1, 1):
        for d in (-1, 1):
            P.add(L.cone(0.034, 0.028, 0.58, 7), 'wood',
                  loc=(x + s * 0.46, y + d * 0.11, 0.0),
                  rot=(d * 0.26, s * 0.20 + rng.uniform(-jitter, jitter), 0.0))
    # the top: two warped boards that do not meet, laid on, not fixed
    for i, yy in enumerate((-0.17, 0.08)):
        P.add(L.box(1.26, 0.22, 0.035), 'wood',
              loc=(x, y + yy, COUNTER + i * 0.006),
              rot=(rng.uniform(-0.035, 0.035), rng.uniform(-0.02, 0.02),
                   rng.uniform(-0.04, 0.04)))


def _counter(P, x, y, w, tier, rng):
    """A built counter: a boarded front and a true top. Stages 2-4."""
    pal_jit = 0.012 if tier >= 3 else 0.03
    for s in (-1, 1):
        P.add(L.box(0.085, 0.085, COUNTER), 'wood',
              loc=(x + s * (w / 2.0 - 0.06), y, COUNTER / 2.0))
    P.add(L.box(w, 0.09, COUNTER - 0.10), 'wood', loc=(x, y - 0.19, (COUNTER - 0.10) / 2.0))
    P.add(L.box(w + 0.10, 0.52, 0.045), 'wood',
          loc=(x, y, COUNTER + 0.022), rot=(0.0, rng.uniform(-pal_jit, pal_jit), 0.0))
    if tier >= 3:        # a dressed kerb edge under the counter - paid work
        P.add(L.box(w + 0.16, 0.60, 0.055), 'stone2', loc=(x, y, 0.027))


def _goods(P, x, y, n, tier, rng):
    """Crates, sacks and barrels. Sparse and tired at stage 1, piled at 4."""
    for i in range(n):
        k = rng.random()
        ox = rng.uniform(-0.42, 0.42)
        oy = rng.uniform(-0.14, 0.14)
        if k < 0.42:      # a crate
            s = rng.uniform(0.15, 0.21)
            P.add(L.box(s, s * 0.8, s * 0.72), 'goods',
                  loc=(x + ox, y + oy, COUNTER + 0.045 + s * 0.36),
                  rot=(0, 0, rng.uniform(0, TAU)))
        elif k < 0.76:    # a sack, slumped
            P.add(L.sphere(0.105, 0.085, 0.125, 10, 7), 'goods',
                  loc=(x + ox, y + oy, COUNTER + 0.045 + 0.11))
        else:             # a barrel
            P.add(L.cone(0.095, 0.085, 0.24, 10), 'wood',
                  loc=(x + ox, y + oy, COUNTER + 0.045))
            if tier >= 2:
                for z in (0.06, 0.18):
                    P.add(L.cone(0.101, 0.101, 0.018, 10), 'iron',
                          loc=(x + ox, y + oy, COUNTER + 0.045 + z))


def _leanto(P, x, y, w, depth, cloth, rng, jitter):
    """A SINGLE SLOPE over the stall - NOT walked under. Stage 2.

    Front eave 1.70 over the counter, back 2.35. The customer stands in FRONT
    of this, which is the only reason a 2.45-tall figure is not wearing it."""
    for s in (-1, 1):
        P.add(L.cone(0.055, 0.046, 1.70, 8), 'wood',
              loc=(x + s * (w / 2.0 - 0.04), y - depth / 2.0 + 0.10, 0.0))
        P.add(L.cone(0.055, 0.046, 2.35, 8), 'wood',
              loc=(x + s * (w / 2.0 - 0.04), y + depth / 2.0 - 0.10, 0.0))
    pitch = math.atan2(2.35 - 1.70, depth - 0.20)
    P.add(L.box(w + 0.16, (depth - 0.20) / math.cos(pitch), 0.028), cloth,
          loc=(x, y, (1.70 + 2.35) / 2.0), rot=(pitch, 0.0, 0.0))
    # the cloth SAGS between the posts - two shallow swags, the tell of cloth
    for s in (-1, 1):
        P.add(L.box(0.05, depth - 0.24, 0.032), 'rope',
              loc=(x + s * (w / 2.0 - 0.04), y, (1.70 + 2.35) / 2.0 + 0.022),
              rot=(pitch, 0.0, 0.0))


def _stallroof(P, x, y, w, depth, cloth, rng):
    """A RIDGED stall roof, stage 3-4. Ridge 2.95, eaves 2.30 - the trader
    stands under the ridge line and his helmet (2.453) clears it."""
    for s in (-1, 1):
        for d in (-1, 1):
            P.add(L.box(0.075, 0.075, 2.30), 'wood',
                  loc=(x + s * (w / 2.0 - 0.05), y + d * (depth / 2.0 - 0.09), 1.15))
    P.add(L.box(w + 0.12, 0.07, 0.07), 'trim', loc=(x, y, 2.95))
    half = depth / 2.0
    pitch = math.atan2(0.65, half)
    for d in (-1, 1):
        P.add(L.box(w + 0.20, half / math.cos(pitch), 0.030), cloth,
              loc=(x, y + d * half / 2.0, 2.95 - 0.325), rot=(-d * pitch, 0.0, 0.0))
    # cross-braces: the frame is CARPENTRY now, not two sticks and hope
    for s in (-1, 1):
        P.add(aim(L.cone(0.030, 0.030, 0.62, 6),
                  (x + s * (w / 2.0 - 0.05), y - half + 0.30, 2.05),
                  (0.0, 1.0, 0.8)), 'wood')


def _board_and_scale(P, x, y, tier):
    """Content's own words for stage 2: 'a price board, a scale'."""
    P.add(L.box(0.08, 0.08, 1.55), 'wood', loc=(x, y, 0.775))
    P.add(L.box(0.62, 0.05, 0.46), 'trim', loc=(x, y - 0.05, 1.42))
    for i in range(4):                       # chalked lines, read as writing
        P.add(L.box(0.40 - (i % 2) * 0.13, 0.012, 0.030), 'stone',
              loc=(x - 0.04 + (i % 2) * 0.05, y - 0.082, 1.56 - i * 0.095))
    # the scale: a post, a beam, two pans on cords
    P.add(L.box(0.07, 0.07, 0.96), 'wood', loc=(x + 0.95, y, 0.48))
    P.add(L.box(0.74, 0.045, 0.045), 'iron', loc=(x + 0.95, y, 0.98))
    for s in (-1, 1):
        P.add(L.cone(0.006, 0.006, 0.20, 5), 'rope', loc=(x + 0.95 + s * 0.33, y, 0.78))
        P.add(L.cone(0.115, 0.095, 0.030, 12), 'iron',
              loc=(x + 0.95 + s * 0.33, y, 0.762))


def _cobbles(P, w, d, rng, lanes=()):
    """A cobbled ground slab with LANES left in it, stage 3-4. The paving is
    half of how the stage reads, so it is part of the body, not the terrain."""
    P.add(L.box(w, d, 0.05), 'stone2', loc=(0.0, 0.0, 0.025))
    nx, ny = int(w / 0.34), int(d / 0.30)
    for i in range(nx):
        for j in range(ny):
            cx = -w / 2.0 + 0.17 + i * 0.34 + rng.uniform(-0.02, 0.02)
            cy = -d / 2.0 + 0.15 + j * 0.30 + rng.uniform(-0.02, 0.02)
            if any(abs(cy - ly) < lw / 2.0 for ly, lw in lanes):
                continue
            P.add(L.box(rng.uniform(0.25, 0.30), rng.uniform(0.21, 0.26), 0.045),
                  'stone', loc=(cx, cy, 0.062), rot=(0, 0, rng.uniform(0, 0.25)))


def _criers_step(P, x, y):
    """'a second crier's step' - content's words. Two steps and a block, and
    the top at 0.62 puts a man's head above the awnings, which is the point."""
    P.add(L.box(1.40, 1.10, 0.20), 'stone', loc=(x, y, 0.10))
    P.add(L.box(1.08, 0.84, 0.21), 'stone', loc=(x, y, 0.305))
    P.add(L.box(0.80, 0.62, 0.21), 'stone2', loc=(x, y, 0.515))



# ------------------------------------------------------------- signature props
# A market is for AGREEING WHAT A THING WEIGHS. Stage 1 has nothing to weigh and
# nobody to agree with; stage 4 weighs for the whole district in public. All
# props sit inside the existing footprint (the gate checks growth <= 0.05 m).
def _sig_t1(P):
    sr = random.Random(41)
    # the trader's seat: an upturned crate, not a stool
    P.add(L.box(0.38, 0.30, 0.30), 'wood', loc=(0.30, 0.80, 0.15), rot=(0.05, 0.0, 0.4))
    # a sack of roots tipped on the ground, the roots rolled out of it
    P.add(L.sphere(0.30, 0.20, 0.09, 10, 7), 'cloth_a', loc=(-1.55, 0.85, 0.07), rot=(0, 0, 0.5))
    for k in range(7):
        P.add(L.sphere(0.065, 0.055, 0.055, 8, 6), 'goods',
              loc=(-1.55 + sr.uniform(-0.30, 0.34), 0.85 + sr.uniform(-0.34, 0.20), 0.05))
    # a cracked pot, on its side, and the shards nobody swept
    P.add(L.cone(0.17, 0.13, 0.26, 10), 'stone2', loc=(1.55, 0.88, 0.14), rot=(0.0, 1.35, 0.3))
    for k in range(3):
        P.add(L.box(sr.uniform(0.07, 0.11), sr.uniform(0.05, 0.08), 0.015), 'stone2',
              loc=(1.30 + sr.uniform(-0.12, 0.12), 0.70 + sr.uniform(-0.15, 0.15), 0.01),
              rot=(0, 0, sr.uniform(0, TAU)))


def _sig_t2(P):
    sr = random.Random(42)
    # a hand-barrow parked in the lane, two baskets in it: goods come in by hand
    bx, by = 2.15, -0.15
    P.add(L.box(0.95, 0.56, 0.06), 'wood', loc=(bx, by, 0.36))
    for s in (-1, 1):
        P.add(L.box(0.95, 0.05, 0.16), 'wood', loc=(bx, by + s * 0.255, 0.44))
    P.add(L.box(0.05, 0.56, 0.16), 'wood', loc=(bx + 0.45, by, 0.44))
    P.add(aim(L.cone(0.20, 0.20, 0.06, 12), (bx + 0.62, by + 0.03, 0.21), (0.0, 1.0, 0.0)), 'iron')
    for s in (-1, 1):
        P.add(L.box(0.80, 0.045, 0.045), 'wood', loc=(bx - 0.85, by + s * 0.22, 0.34))
        P.add(L.box(0.05, 0.05, 0.34), 'wood', loc=(bx - 0.30, by + s * 0.22, 0.17))
    for k, ox in enumerate((-0.18, 0.20)):
        P.add(L.cone(0.17, 0.14, 0.26, 10), 'wood', loc=(bx + ox, by, 0.39))
        P.add(L.cone(0.175, 0.175, 0.025, 10), 'rope', loc=(bx + ox, by, 0.62))
        P.add(L.sphere(0.13, 0.13, 0.07, 9, 6), 'goods', loc=(bx + ox, by, 0.66))
    # the set of iron weights, on a flat stone by the scale: the town now weighs
    P.add(L.box(0.95, 0.30, 0.05), 'stone2', loc=(-0.85, -1.66, 0.025))
    for k in range(5):
        r = 0.055 + k * 0.012
        P.add(L.cone(r, r * 0.78, 0.07 + k * 0.022, 9), 'iron',
              loc=(-1.20 + k * 0.17, -1.66, 0.05))


def _sig_t3(P):
    sr = random.Random(43)
    # THE STANDARD MEASURE: a stone bushel on a plinth in the lane, iron-banded,
    # the strike-stick chained to it. Somebody paid a mason to fix what a bushel is.
    mx, my = -1.20, -0.05
    P.add(L.box(0.92, 0.92, 0.30), 'stone', loc=(mx, my, 0.15))
    P.add(L.cone(0.31, 0.28, 0.46, 14), 'stone2', loc=(mx, my, 0.30))
    for z in (0.34, 0.60):
        P.add(L.cone(0.325, 0.325, 0.03, 14), 'iron', loc=(mx, my, z))
    P.add(L.cone(0.25, 0.25, 0.012, 14), 'trim', loc=(mx, my, 0.762))      # the grain, struck level
    P.add(L.cone(0.018, 0.018, 0.62, 6), 'wood', loc=(mx + 0.34, my - 0.34, 0.30), rot=(0.0, 1.3, 0.5))
    pts = [(mx + 0.30, my - 0.05, 0.50), (mx + 0.40, my - 0.20, 0.36), (mx + 0.40, my - 0.30, 0.34)]
    P.raw(L.tube(pts, [0.012, 0.012, 0.012], 5), 'iron')
    # a stone trough for the carters' beasts, water not modelled - it is stone and a lip
    tx, ty = -3.40, -0.05
    P.add(L.box(1.30, 0.46, 0.08), 'stone', loc=(tx, ty, 0.04))
    for s in (-1, 1):
        P.add(L.box(1.30, 0.07, 0.30), 'stone', loc=(tx, ty + s * 0.195, 0.15))
        P.add(L.box(0.07, 0.46, 0.30), 'stone', loc=(tx + s * 0.615, ty, 0.15))
    # a lantern post at the lane's mouth: lit after dark, which is when the cobbles earn it
    lx, ly = 1.65, 0.55
    P.add(L.box(0.10, 0.10, 2.20), 'wood', loc=(lx, ly, 1.10))
    P.add(L.box(0.40, 0.05, 0.05), 'iron', loc=(lx + 0.18, ly, 2.10))
    P.add(L.cone(0.09, 0.07, 0.20, 8), 'iron', loc=(lx + 0.34, ly, 1.84))


def _sig_t4(P):
    sr = random.Random(44)
    # THE PUBLIC BEAM: stone posts, a lintel, a beam on chains, two pans. A sack in one
    # pan, the stone weight in the other. Anyone may bring a thing and see it weighed.
    tx, ty = 4.30, 1.55
    P.add(L.box(1.90, 1.00, 0.12), 'stone2', loc=(tx, ty, 0.06))
    for s in (-1, 1):
        P.add(L.box(0.28, 0.28, 2.50), 'stone', loc=(tx + s * 0.62, ty, 1.31))
    P.add(L.box(1.72, 0.32, 0.20), 'stone', loc=(tx, ty, 2.66))
    P.add(L.cone(0.012, 0.012, 0.55, 5), 'iron', loc=(tx, ty, 2.04))
    P.add(L.box(1.30, 0.07, 0.07), 'iron', loc=(tx, ty, 2.02))
    for s in (-1, 1):
        P.add(L.cone(0.010, 0.010, 0.60, 5), 'iron', loc=(tx + s * 0.62, ty, 1.43))
        P.add(L.cone(0.30, 0.26, 0.05, 14), 'iron', loc=(tx + s * 0.62, ty, 1.38))
    P.add(L.sphere(0.20, 0.17, 0.15, 10, 7), 'goods', loc=(tx + 0.62, ty, 1.58))
    P.add(L.box(0.22, 0.22, 0.16), 'stone2', loc=(tx - 0.62, ty, 1.50))
    # two lantern posts, iron now and not wood, at the district's edge
    for ly in (-0.90, -3.90):
        lx = -6.30
        P.add(L.box(0.12, 0.12, 2.30), 'iron', loc=(lx, ly, 1.15))
        P.add(L.box(0.46, 0.05, 0.05), 'iron', loc=(lx + 0.20, ly, 2.20))
        P.add(L.cone(0.10, 0.08, 0.22, 8), 'trim', loc=(lx + 0.38, ly, 1.92))


# ------------------------------------------------------------------ the stages
def market_t1():
    """STAGE 1 - ROPE AND TRESTLES. Three bare stalls on a green.

    No cloth, no paving, no iron. Two barked poles with a rope strung between
    them is the entire market infrastructure; the stalls are planks on crossed
    sticks and the goods are three things nobody has sold."""
    P = Parts("market_t1")
    rng = P.rng
    w, d = SPAN[1]
    xs = (-1.45, 0.0, 1.45)
    for x in xs:
        _trestle(P, x, 0.10, rng, jitter=0.07)
        _goods(P, x, 0.10, 2, 1, rng)
    # the rope: two barked poles and a line that SAGS. Tops at 2.30 - the
    # tallest thing here, and the only thing holding the market together.
    for s in (-1, 1):
        P.add(L.cone(0.062, 0.048, 2.30, 9), 'wood',
              loc=(s * (w / 2.0 - 0.25), -0.95, 0.0), rot=(0.0, s * 0.045, 0.0))
    pts = [(-(w / 2.0 - 0.25), -0.95, 2.22), (-0.7, -0.95, 1.96),
           (0.7, -0.95, 1.94), ((w / 2.0 - 0.25), -0.95, 2.20)]
    P.raw(L.tube(pts, [0.016, 0.014, 0.014, 0.016], 6), 'rope')
    for s in (-1, 1):                      # lashings, because there is no iron
        for k in range(3):
            P.add(L.cone(0.070, 0.070, 0.015, 9), 'rope',
                  loc=(s * (w / 2.0 - 0.25), -0.95, 2.14 + k * 0.021),
                  rot=(1.5708, 0.0, 0.0))
    # trodden ground: a few tufts and the stones nobody cleared
    for i in range(9):
        P.add(L.box(rng.uniform(0.10, 0.17), rng.uniform(0.08, 0.14), 0.06), 'stone2',
              loc=(rng.uniform(-w / 2.0, w / 2.0), rng.uniform(-d / 2.0, d / 2.0),
                   0.03), rot=(0, 0, rng.uniform(0, TAU)))
    if SIG:
        P.sig_from = len(P.items)
        _sig_t1(P)
        P.sig_to = len(P.items)
    return P


def market_t2():
    """STAGE 2 - AWNINGS. Eight stalls, cloth in red and ochre, a board, a scale.

    The town has spent on CLOTH and on a counter. Nothing is paved yet and the
    frames are still round poles, so it is the same market in better repair -
    which is the whole point of a wear ladder."""
    P = Parts("market_t2")
    rng = P.rng
    w, d = SPAN[2]
    for r, y in ((0, 0.95), (1, -1.35)):
        for i in range(4):
            x = -2.55 + i * 1.70
            cloth = 'cloth_a' if (i + r) % 2 == 0 else 'cloth_b'
            _counter(P, x, y, 1.42, 2, rng)
            _goods(P, x, y, 3, 2, rng)
            _leanto(P, x, y, 1.42, 1.55, cloth, rng, jitter=0.03)
    _board_and_scale(P, -w / 2.0 + 0.45, -d / 2.0 + 0.55, 2)
    for i in range(7):                       # the path folk have worn between rows
        P.add(L.box(rng.uniform(0.30, 0.44), rng.uniform(0.26, 0.38), 0.045), 'stone2',
              loc=(rng.uniform(-w / 2.3, w / 2.3), rng.uniform(-0.32, 0.12), 0.022),
              rot=(0, 0, rng.uniform(0, TAU)))
    if SIG:
        P.sig_from = len(P.items)
        _sig_t2(P)
        P.sig_to = len(P.items)
    return P


def market_t3():
    """STAGE 3 - THE COBBLED MARKET. Sixteen stalls, cobbles, lanes, a step.

    Paved, lanes marked, the frames squared and braced, and a crier's step so a
    second voice can be heard over the rows. The stalls gain stone kerbs - the
    tell that somebody paid a mason."""
    P = Parts("market_t3")
    rng = P.rng
    w, d = SPAN[3]
    _cobbles(P, w, d, rng, lanes=((-0.05, 1.30),))
    for r, y in ((0, 1.85), (1, -1.95)):
        for i in range(8):
            x = -4.20 + i * 1.20
            cloth = 'cloth_a' if (i + r) % 2 == 0 else 'cloth_b'
            _counter(P, x, y, 1.00, 3, rng)
            _goods(P, x, y, 3, 3, rng)
            _stallroof(P, x, y, 1.00, 1.70, cloth, rng)
    _criers_step(P, w / 2.0 - 1.05, -0.05)
    if SIG:
        P.sig_from = len(P.items)
        _sig_t3(P)
        P.sig_to = len(P.items)
    return P


def market_t4():
    """STAGE 4 - THE MARKET DISTRICT. Twenty-eight stalls, shopfronts, a
    covered hall, a caravan yard.

    'Shops that have doors.' The hall is the one thing here a figure genuinely
    walks under, so its eave is 3.00 and its ridge 4.30 against a figure that
    stands 2.453 - measured, not guessed. Nothing is lashed and nothing is
    patched; the kerb is dressed and the trim is painted."""
    P = Parts("market_t4")
    rng = P.rng
    w, d = SPAN[4]
    _cobbles(P, w, d, rng, lanes=((1.05, 1.15), (-1.95, 1.15)))

    # --- the covered hall: 8 stalls under one roof, walked under at 3.00
    hw, hd, hx, hy = 7.4, 3.4, -2.3, 2.95
    for s in (-1, 1):
        for i in range(4):
            P.add(L.box(0.17, 0.17, 3.00), 'wood',
                  loc=(hx - hw / 2.0 + 0.30 + i * (hw - 0.60) / 3.0,
                       hy + s * (hd / 2.0 - 0.15), 1.50))
    P.add(L.box(hw + 0.30, 0.10, 0.10), 'trim', loc=(hx, hy, 4.30))
    pitch = math.atan2(1.30, hd / 2.0)
    for s in (-1, 1):
        P.add(L.box(hw + 0.40, (hd / 2.0) / math.cos(pitch), 0.09), 'trim',
              loc=(hx, hy + s * hd / 4.0, 4.30 - 0.65), rot=(-s * pitch, 0.0, 0.0))
        P.add(L.box(hw + 0.44, 0.10, 0.17), 'wood',
              loc=(hx, hy + s * (hd / 2.0 + 0.05), 3.00))
    for i in range(8):                       # 8 of the 28, under the hall
        x = hx - hw / 2.0 + 0.75 + (i % 4) * (hw - 1.5) / 3.0
        y = hy + (0.85 if i < 4 else -0.85)
        _counter(P, x, y, 1.10, 4, rng)
        _goods(P, x, y, 4, 4, rng)

    # --- the shopfronts: walls with DOORS and shutters, along the back edge
    for i in range(3):
        x = 1.30 + i * 2.70
        y = d / 2.0 - 1.25
        P.add(L.box(2.50, 2.30, 0.14), 'stone2', loc=(x, y, 0.07))
        P.add(L.box(2.50, 0.22, 2.70), 'stone', loc=(x, y + 1.04, 1.42))
        for s in (-1, 1):
            P.add(L.box(0.22, 2.30, 2.70), 'stone', loc=(x + s * 1.14, y, 1.42))
        P.add(L.box(2.50, 0.18, 0.60), 'stone', loc=(x, y - 1.06, 2.42))   # lintel
        P.add(L.box(0.92, 0.12, 1.92), 'wood', loc=(x - 0.62, y - 1.06, 1.10))  # door
        P.add(L.cone(0.055, 0.055, 0.12, 8), 'iron',
              loc=(x - 0.24, y - 1.12, 1.15), rot=(1.5708, 0.0, 0.0))       # handle
        for s in (-1, 1):                                                   # shutters
            P.add(L.box(0.46, 0.09, 0.92), 'trim',
                  loc=(x + 0.66 + s * 0.26, y - 1.10, 1.46), rot=(0.0, 0.0, s * 0.12))
        P.add(L.box(2.70, 0.10, 0.16), 'trim', loc=(x, y - 1.12, 2.78))     # painted fascia
        pitch2 = math.atan2(0.70, 1.15)
        for s in (-1, 1):
            P.add(L.box(2.74, 1.15 / math.cos(pitch2), 0.08), 'trim',
                  loc=(x, y + s * 0.575, 3.08 - 0.35), rot=(-s * pitch2, 0.0, 0.0))

    # --- stalls in rows: 16 of the 28
    for r, y in ((0, 0.10), (1, -3.05)):
        for i in range(8):
            x = -5.60 + i * 1.60
            cloth = 'cloth_a' if (i + r) % 2 == 0 else 'cloth_b'
            _counter(P, x, y, 1.05, 4, rng)
            _goods(P, x, y, 3, 4, rng)
            _stallroof(P, x, y, 1.05, 1.60, cloth, rng)

    # --- the caravan yard: a cart, and 4 of the 28 working off its tailboard
    cx, cy = w / 2.0 - 1.85, -d / 2.0 + 1.60
    P.add(L.box(2.40, 1.30, 0.18), 'wood', loc=(cx, cy, 0.95))
    for s in (-1, 1):
        P.add(L.box(2.40, 0.12, 0.52), 'wood', loc=(cx, cy + s * 0.59, 1.30))
    P.add(L.box(0.12, 1.30, 0.52), 'wood', loc=(cx - 1.14, cy, 1.30))
    for s in (-1, 1):
        for dd in (-1, 1):
            P.add(aim(L.cone(0.40, 0.40, 0.13, 14), (cx + dd * 0.80, cy + s * 0.70, 0.42),
                      (0.0, 1.0, 0.0)), 'iron')
    P.add(aim(L.cone(0.07, 0.05, 1.70, 8), (cx + 1.95, cy, 0.60), (1.0, 0.0, -0.35)), 'wood')
    for i in range(4):
        _counter(P, cx - 0.70 + (i % 2) * 1.40, cy + (1.35 if i < 2 else -1.35), 1.00, 4, rng)
        _goods(P, cx - 0.70 + (i % 2) * 1.40, cy + (1.35 if i < 2 else -1.35), 3, 4, rng)
    for i in range(6):                       # crates stacked in the yard
        P.add(L.box(0.30, 0.26, 0.26), 'goods',
              loc=(cx - 1.4 + rng.uniform(-0.5, 0.5), cy + rng.uniform(-0.9, 0.9),
                   0.18 + (i % 2) * 0.27), rot=(0, 0, rng.uniform(0, TAU)))
    if SIG:
        P.sig_from = len(P.items)
        _sig_t4(P)
        P.sig_to = len(P.items)
    return P


ORDER = ("market_t1", "market_t2", "market_t3", "market_t4")
BUILDERS = {"market_t1": market_t1, "market_t2": market_t2,
            "market_t3": market_t3, "market_t4": market_t4}
CANON = {
    "market_t1": ("Rope and Trestles",   1, "3 stalls. Poles, a sagging rope, planks on sticks."),
    "market_t2": ("Awnings",             2, "8 stalls. Red and ochre cloth, a price board, a scale."),
    "market_t3": ("The Cobbled Market",  3, "16 stalls. Cobbles, lanes, braced frames, a crier's step."),
    "market_t4": ("The Market District", 4, "28 stalls. Shopfronts, a covered hall, a caravan yard."),
}
GROWTH = "free"
SHEET_TITLE = "BELLMIRE MARKET - THE STAGED GROWTH, 1 TO 4. ONE PIVOT, ONE CAMERA, ONE SCALE."
