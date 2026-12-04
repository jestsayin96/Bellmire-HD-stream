# TOWN_HOUSE_B TIER LADDER

Report: `renders/art/town/house_b/_report.json` — **GREEN**, zero errors.
Generator: `tools/art/housegen.py --shape b`
Base pack mesh: `mk_house_b.glb` (MegaKit, CC0)

## IDENTITY

Shape b is THE TALL NARROW TOWNHOUSE. Content's district tier descriptions
apply to all four house shapes (a-d). Shape b's plot is the narrowest of
the four (5.51 × 7.59 m), producing a tall narrow profile that reads as a
row townhouse at t2/t3.

## GROWTH MODE: MONOTONIC

Height grows at every step: t1 → t2 → t3.

| tier | height (m) | footprint W×D (m) | tris   | GLB (MB) | front silhouette |
|------|-----------|-------------------|--------|----------|-----------------|
| t1   | 4.66      | 5.24 × 7.33       | 244    | 0.023    | 250,836 px      |
| t2   | 9.23      | 5.51 × 7.59       | 24,514 | 1.024    | 236,341 px      |
| t3   | 13.09     | 5.51 × 7.59       | 29,644 | 1.377    | 232,968 px      |

## TIER PROGRESSION — WHAT THE VIEWER SEES

**t1 "Low thatch hut"** — Single-storey daub-and-thatch hut with round door.
Materials: MI_Dirt (ground), MI_Plaster (walls), MI_WoodTrim_Wear (frame),
MI_Grass (thatch roof), MI_RoundTiles (ridge). 244 triangles — procedural
geometry, no pack modules above ground.

**t2 "Timber house, tiled roof"** — Full two-storey timber-framed townhouse.
t2_cut at 5.90 m (stone footing plus one full storey of timber). Round door.
Stone footing (MI_RockTrim 0–3.01 m), timber frame above. The cut is NOT
shape a's 2.95: b's stone band is taller and cutting at a's value would clip
away all timber, leaving a stone box. Nine materials including MI_WindowGlass.

**t3 "Stone-footed, glazed, tall"** — The full pack mesh (mk_house_b.glb) with
all three storeys and the complete roof assembly. Same footprint as t2, 42%
taller. 29,644 tris.

## t2 CUT RATIONALE

t2/t3 height ratio: 0.705 (9.23/13.09). Shape a shipped 0.644, shape c 0.711.
The acceptance test is "the progression reads at a glance on the side-by-side
sheet", which ratio alone does not prove — the render sheet is the instrument.

## PIVOT CONTRACT

All tiers share one origin: footprint centre, ground plane, street side +Z.
Tier swap changes mesh only.

## CONTENT WIRING THE GAME BUILD MUST DO

- `town_buildings.tier_levels` bands: t1 = town 1-4, t2 = 5-8, t3 = 9-12.
- 61 ordinary houses across 8 districts. Shape b: 15 of 61.
- District colour applied by `town.gd _dress()` using KIT_MAT_NAMES.
