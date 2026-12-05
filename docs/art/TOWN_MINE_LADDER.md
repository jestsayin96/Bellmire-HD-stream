# Town Mine — Tier Ladder

**Filed:** 29 Nov 2026, ~11:05 CT. Art lane.  
**Generator:** `tools/art/minegen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content)

| Tier | Name           | Lvl | Description |
|------|----------------|-----|-------------|
| t1   | The Dig        |  1  | Two props and a sagging lintel over a scrape. |
| t2   | The Mine       |  2  | Squared portal, a windlass, a tool hut, a bin. |
| t3   | The Deep Mine  |  3  | Stone portal, headframe and sheave, winding house, lit. |

## Growth Mode: MONOTONIC

Height grows at every step: t1 is a scrape (3.96m), t2 is a squared entrance
with a windlass (4.26m), t3 is a stone portal with a headframe (8.69m).

## Measurements

| Tier | Dims (m)              | GLB (MB) | Tri | Obj |
|------|-----------------------|----------|-----|-----|
| t1   |  4.02 × 3.62 × 3.96  | 0.016    |  66 |  11 |
| t2   | 10.96 × 4.90 × 4.26  | 0.042    | 180 |  27 |
| t3   | 12.36 × 5.40 × 8.69  | 0.100    | 414 |  67 |

NOTE: These are very small GLBs — all procedural geometry (mine entrances,
not full buildings with pack modules). The mine is a hole in the ground with
structures around it, not a walled building.

## Sheet Gates

- **Blank:** 324,670 opaque px ✓
- **Border:** 0 alpha px ✓
- **Subject seen:** 179,014 moved px ✓
- **Labels:** all carry ink (t1=2684, t2=2648, t3=3604 px) ✓
- **Silhouette growth:** t1=23,520 → t2=41,335 → t3=80,471 px (monotonic) ✓

## Renders

- Side-by-side sheet: `renders/art/town/mine/_tiers_side_by_side.png`
- Per-tier views: `renders/art/town/mine/<tier>/`

## Wiring the Game Build Must Do

The mine tiers are imported. The game build must wire the tier swap.

## Asset Sources

All procedural geometry in `minegen.py`. No pack modules, no CC-BY assets.
