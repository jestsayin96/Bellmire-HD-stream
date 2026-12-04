# TOWN_HOUSE_D TIER LADDER

Report: `renders/art/town/house_d/_report.json` — **GREEN**, zero errors.
Generator: `tools/art/housegen.py --shape d`
Base pack mesh: `mk_house_d.glb` (MegaKit, CC0)

## IDENTITY

Shape d shares shape a's WIDTH on THE DEEPEST PLOT of the four (8.25 × 11.85 m),
with a's height (11.14 m) and a's roof assembly. Its walls stop at 6.25 m like
shape c's. See `docs/art/HOUSE_D_IS_HOUSE_A_THE_TWIN_MEASUREMENT.md` for the
twin analysis: d's t1 and a's t1 share storey height and roof pitch to four
decimals, which is the pack's doing (both use the same roof assembly), not a
defect. The form difference is GABLE FRONT: d's t1 uses `--gable-front`, yawing
the hut +90° so the gable faces the road instead of the eaves.

## GROWTH MODE: MONOTONIC

Height grows at every step: t1 → t2 → t3.

| tier | height (m) | footprint W×D (m) | tris   | GLB (MB) | front silhouette |
|------|-----------|-------------------|--------|----------|-----------------|
| t1   | 4.71      | 6.44 × 10.55      | 244    | 0.024    | 207,003 px      |
| t2   | 8.07      | 8.25 × 11.85      | 34,460 | 1.437    | 222,080 px      |
| t3   | 11.14     | 8.25 × 11.85      | 36,418 | 1.546    | 244,461 px      |

## TIER PROGRESSION — WHAT THE VIEWER SEES

**t1 "Low thatch hut, gable-front"** — Single-storey daub-and-thatch hut,
gable facing the road. Same width as shape a's hut (6.00 m), deeper (8.00 m)
because d's plot is deeper. Ridge 4.40 m on 2.80 m half-span gives 38.2°
thatch pitch — steeper than a's 27.9°, which is what a narrow gable wants.
Top barely moves (4.40 vs a's 4.36): every hut is one storey, so the thing
that differs is FORM, not height. 244 triangles.

**t2 "Timber house"** — t2_cut at 4.30 m. The kit chimney (Prop_Chimney.001)
tops out at 8.07 m against the squashed roof's 7.82, so on shape d THE
CHIMNEY SETS THE TIER TOP, not the roof. t2/t3 ratio: 0.724 (sits with b's
0.705 and c's 0.711). The cut is d's own, not a's 2.95: a could cut that low
because it authored a chimney box of its own on top; d keeps the kit chimney.

**t3 "Stone-footed, glazed"** — Full pack mesh (mk_house_d.glb). 36,418 tris.
Same height as shape a (11.14 m to four decimals — the pack's roof assembly).

## PIVOT CONTRACT

All tiers share one origin: footprint centre, ground plane, street side +Z.
Tier swap changes mesh only.

## CONTENT WIRING THE GAME BUILD MUST DO

- `town_buildings.tier_levels` bands: t1 = town 1-4, t2 = 5-8, t3 = 9-12.
- 61 ordinary houses across 8 districts. Shape d: 13 of 61.
- District colour applied by `town.gd _dress()` using KIT_MAT_NAMES.
