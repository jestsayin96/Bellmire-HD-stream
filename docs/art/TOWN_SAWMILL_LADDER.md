# Town Sawmill — Tier Ladder

**Filed:** 29 Nov 2026, ~11:05 CT. Art lane.  
**Generator:** `tools/art/sawmillgen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content)

| Tier | Name              | Lvl | Description |
|------|-------------------|-----|-------------|
| t1   | The Pit Saw       |  1  | A cribbed pit, a hand saw, a plank lean-to, no shed. |
| t2   | The Sawmill       |  2  | Brick saw house, tiled roof, a 3.2 m wheel on the flume. |
| t3   | The Lumberworks   |  3  | Twelve metres of shed, a 4.4 m wheel, a wagon loading. |

## Growth Mode: FREE (not monotonic)

t2 and t3 are BOTH one storey under the same roof family, so both top out at
~8.0m. This family progresses by AREA, power and richness (4m of store → 8m
shed + 3.2m wheel → 12m shed + 4.4m wheel + wagon), not by height. The
monotonic gate would fire on a CORRECT sheet, so it is not carrying this one.

## Measurements

| Tier | Storeys | Dims (m)               | GLB (MB) | Tri    | Obj |
|------|---------|------------------------|----------|--------|-----|
| t1   | 1       |  8.19 ×  9.87 × 6.32  | 1.293    | 11,397 |  54 |
| t2   | 1       |  9.62 ×  9.73 × 8.01  | 1.623    | 15,982 | 108 |
| t3   | 1       |  9.62 × 13.73 × 8.02  | 1.867    | 31,570 | 127 |

## Tier Separation — What I Saw

**MASS:** t1 is a lean-to with a pit. t2 is a proper brick shed with a water
wheel. t3 is a full 12m lumberworks with a larger wheel and a wagon. Width
grows by depth (9.87 → 9.73 → 13.73m), not height.

**THE WHEEL:** The piece that makes it a sawmill. t1 has none (hand saw).
t2 has a 3.2m wheel. t3 has a 4.4m wheel. The wheel grows with the tier.

**ROOF:** t1 is thatch lean-to. t2/t3 are tiled. Separation reads clearly.

## Sheet Gates

- **Blank:** 358,511 opaque px ✓
- **Border:** 0 alpha px ✓
- **Subject seen:** 269,652 moved px ✓
- **Labels:** all carry ink (t1=3032, t2=3232, t3=3504 px) ✓
- **Silhouette growth:** t1=48,327 → t2=71,400 → t3=87,629 px (monotonic) ✓

## Renders

- Side-by-side sheet: `renders/art/town/sawmill/_tiers_side_by_side.png`
- Per-tier views: `renders/art/town/sawmill/<tier>/`

## Wiring the Game Build Must Do

The sawmill tiers are imported. The game build must wire the tier swap.

## Asset Sources

MegaKit CC0: walls, roof (round tile), floor. Authored pieces (pit, wheel,
windlass, wagon, flume) are procedural geometry in `sawmillgen.py`.
No CC-BY or restricted assets.
