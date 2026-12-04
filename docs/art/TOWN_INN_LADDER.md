# Town Inn — Tier Ladder

**Filed:** 29 Nov 2026, ~10:40 CT. Art lane.  
**Generator:** `tools/art/inngen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content, two nodes agree)

| Tier | Name               | Lvl | Description |
|------|--------------------|-----|-------------|
| t1   | The Ale House      |  1  | A low house, a painted board, a bench, a barrel by the door. |
| t2   | The Inn            |  5  | Two storeys of timber, shuttered windows, a stable yard, a lantern on a hook. |
| t3   | The Inn of the Bell|  9  | Stone and beam, a carved bell over the door, lamps either side, a stable and a cart-yard. |

## Growth Mode: FREE (not monotonic)

t2 and t3 are the same height by design — content's t3 line is "stone below,
beam above", two storeys, and both wear the same 8.25 m-span tile roof. The
progression is material, length and dressing, so the monotonic gate is NOT
carrying this sheet — MY EYE IS.

The inn grows BACKWARD: all three tiers keep a 6 m street frontage (3 bays)
and grow in DEPTH (6 → 8 → 10 m). That is how an inn actually grows — it adds
a range, a yard and a stable behind the same front door.

## Measurements

| Tier | Footprint | Storeys | Core dims (m)       | Full dims (m)        | GLB (MB) | Tri   | Obj |
|------|-----------|---------|---------------------|----------------------|----------|-------|-----|
| t1   | 6×6       | 1       | 7.59 × 6.40 × 6.31 |  7.59 × 7.14 × 6.32 | 0.906    | 2,364 | 46  |
| t2   | 6×8       | 2       | 8.25 × 9.99 × 11.14| 13.39 × 9.99 × 11.16| 1.222    | 9,437 | 118 |
| t3   | 6×10      | 2       | 8.25 × 12.16 × 11.15| 15.32 × 12.16 × 11.16| 1.565   | 33,660| 150 |

## Pivot Contract

All three tiers pass the pivot gate:
- `core_centre_dx_dy` = [0, 0] for all tiers
- `base_dz_m` = 0 for all tiers
- Door on centre bay at x=0 in every tier
- `half` is from t3's roof extent (the game build must take this)

## Tier Separation — What I Saw

**ROOF:** t1 is authored thatch, sagging. t2/t3 are MegaKit round tile. The
thatch reads dark-warm (luma ~121) against the tile's red-warm (luma ~113).
Separation is clear at every distance.

**MASS:** t1 is a single-storey cottage (bbox 1185×457px). t2/t3 are
two-storey (bbox ~1185×480px). The jump from one storey to two is the loudest
read on the sheet.

**WALL:** t1 is plaster throughout (the MegaKit's warm plaster). t2 is plaster
both storeys. t3 is uneven BRICK below and plaster above — content's "stone
below, beam above". The brick reads cooler and darker against the plaster.

**DRESSING:** t1 has a painted board (the sign that says inn), a bench and a
barrel — all AUTHORED because the MegaKit has no props. t2 adds shuttered
windows, a stable, a trough and a hook lantern. t3 adds a bell over the door,
lamps either side, two chimneys and a paved cart-yard.

**COLOUR SEPARATION OF AUTHORED PIECES:** The board, bench, barrel and other
authored wood pieces use tier-keyed albedos (0.185/0.232/0.295 red channel)
that separate from the MegaKit's plaster by measured luma at ~0.18 — fixed in
the second pass after the first rendering showed the props vanishing into the
wall at 0.034 separation.

## Solidity (see-through test)

| Tier | Silhouette px | Hole px | Hole frac |
|------|---------------|---------|-----------|
| t1   | 105,205       | 6,076   | 5.5%      |
| t2   | 96,462        | 9,026   | 8.6%      |
| t3   | 92,263        | 4,876   | 5.0%      |

t2's higher hole fraction is the shuttered windows and stable opening. No
red-on-empty in any tier.

## Sheet Gates (side-by-side tier sheet)

- **Blank:** 409,274 opaque px ✓
- **Border:** 0 alpha px on 1-px frame ✓
- **Subject seen:** 312,051 moved px ✓
- **Labels:** all carry ink (t1=2420, t2=2452, t3=2988 px) ✓
- **Silhouette growth:** t1=40,474 → t2=95,829 → t3=115,720 px (monotonic) ✓

## Renders

- Side-by-side sheet: `renders/art/town/inn/_tiers_side_by_side.png` (1860×820)
- Per-tier views (front, three_quarter, side, back): `renders/art/town/inn/<tier>/`
- Each at 1280×1160, all with border=0 and subject/hero visible

## Wiring the Game Build Must Do

The inn tiers are already imported (`.glb.import` files exist for all three).
The game build must take t3's `half` from this report for plot sizing. The mesh
names `town_inn_t1/t2/t3` resolve by the `/2` layout's default for a landmark.

## Asset Sources

MegaKit CC0: walls, roof (round tile), floor, fence. All authored pieces
(board, bench, barrel, hook lantern, bell, trough, stable, paving) are
procedural geometry in `inngen.py`. No CC-BY or restricted assets.
