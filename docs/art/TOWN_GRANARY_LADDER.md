# Town Granary — Tier Ladder

**Filed:** 29 Nov 2026, ~11:00 CT. Art lane.  
**Generator:** `tools/art/granarygen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content)

| Tier | Name              | Lvl | Description |
|------|-------------------|-----|-------------|
| t1   | The Barn          |  1  | A thatched barn, wide doors, a sack by the wall. |
| t2   | The Granary       |  5  | A tall granary with a hoist, shuttered upper, barrels. |
| t3   | The Storehouse    |  9  | A stone storehouse, two floors, a crane and a loading bay. |

## Growth Mode: MONOTONIC

t1 is a single-storey barn (6.33m). t2 is a taller single-storey with a loft
(8.96m). t3 is a full two-storey stone building (12.09m). Height grows at
every step, so the monotonic gate carries this sheet.

## Measurements

| Tier | Storeys | Dims (m)              | GLB (MB) | Tri    | Obj |
|------|---------|-----------------------|----------|--------|-----|
| t1   | 1       |  8.19 × 6.11 × 6.33  | 1.304    | 11,461 |  59 |
| t2   | 1       |  8.25 × 9.68 × 8.96  | 1.633    | 16,316 |  62 |
| t3   | 2       |  8.25 × 9.68 × 12.09 | 1.701    | 52,880 |  88 |

## Pivot Contract

All three tiers pass the pivot gate:
- `core_centre_dx_dy` = verified by gate
- `base_dz_m` = 0 for all tiers

## Tier Separation — What I Saw

**HEIGHT:** The loudest read. t1 is a low barn, t2 reaches with its hoist arm,
t3 is a proper two-storey storehouse. Sheet silhouette heights: 249 → 351 →
458 px — the progression is clear at every distance.

**WALL:** t1 is plaster/timber. t2 is plaster with shuttered loft windows.
t3 is uneven brick — stone throughout, as a storehouse protecting grain should
be.

**ROOF:** t1 is authored thatch. t2/t3 are MegaKit round tile. The thatch
reads warm-brown against the tile's red.

**DRESSING:** t1 has sacks by the wall. t2 adds a hoist, barrels, upper
shutters. t3 adds a crane, a loading bay, and a second floor of storage.

## Sheet Gates (side-by-side tier sheet)

- **Blank:** 420,944 opaque px ✓
- **Border:** 0 alpha px on 1-px frame ✓
- **Subject seen:** 321,284 moved px ✓
- **Labels:** all carry ink (t1=3084, t2=3448, t3=3644 px) ✓
- **Silhouette growth:** t1=51,140 → t2=78,994 → t3=118,311 px (monotonic) ✓

## Renders

- Side-by-side sheet: `renders/art/town/granary/_tiers_side_by_side.png` (1860×820)
- Per-tier views (front, three_quarter, side, back): `renders/art/town/granary/<tier>/`

## Wiring the Game Build Must Do

The granary tiers are imported. `mesh_see` lines exist (commit 3ffe5588).
The game build must take t3's dims for plot sizing. NOTE: `lm_granary` is
also the BARN of every farm steading (instantiated 4× at level 1 via
`town.gd:3098`), so a tier swap affects the mill district landmark AND
three farm steadings. The granary has NO `_site()` registration — the
wiring for the tier swap hook is the game build's to add.

## Asset Sources

MegaKit CC0: walls, roof (round tile), floor. All authored pieces (hoist,
crane, sacks, loading bay) are procedural geometry in `granarygen.py`.
No CC-BY or restricted assets.
