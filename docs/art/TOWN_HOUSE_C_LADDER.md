# TOWN_HOUSE_C TIER LADDER

Report: `renders/art/town/house_c/_report.json` — **GREEN**, zero errors.
Generator: `tools/art/housegen.py --shape c`
Base pack mesh: `mk_house_c.glb` (MegaKit, CC0)

## IDENTITY

Shape c is THE WIDE STEEP-ROOFED STONE HOUSE. Content's district tier
descriptions apply to all four house shapes. Shape c has the widest plot
of the four (9.95 × 10.33 m) and its roof is taller than its walls — the
roof assembly runs 5.47–12.25 m (6.78 m of roof on 6.25 m of wall).

## GROWTH MODE: MONOTONIC

Height grows at every step: t1 → t2 → t3.

| tier | height (m) | footprint W×D (m) | tris   | GLB (MB) | front silhouette |
|------|-----------|-------------------|--------|----------|-----------------|
| t1   | 4.71      | 7.04 × 8.15       | 244    | 0.023    | 250,691 px      |
| t2   | 8.71      | 9.95 × 10.33      | 33,294 | 1.385    | 218,520 px      |
| t3   | 12.25     | 9.95 × 10.33      | 35,508 | 1.511    | 233,601 px      |

## TIER PROGRESSION — WHAT THE VIEWER SEES

**t1 "Low thatch hut"** — Single-storey daub-and-thatch hut with round door.
Width kept modest (6.20 m) despite the wide plot — a hut that fills its plot
stops reading as a hut. Finding C-FIVE: the first candidate (7.00 × 7.80)
read as a lean-to or market stall from the stream camera, not a hut. A modest
hut on the biggest plot is the honest level-1 reading. 244 triangles.

**t2 "Timber house, tiled roof"** — One-storey timber house. t2_cut at 4.50 m.
The full glazed band (1.07–5.74 m) loses its upper row to the clip, so t2 is
a one-storey house and t3 is two. The t2/t3 height ratio is 0.711, sitting
with shape b's 0.705. Nine materials.

**t3 "Stone-footed, glazed, tall"** — Full two-storey pack mesh with the steep
roof. 35,508 tris, 1.511 MB. The tallest part of the roof is NOT the ridge
but the assembly's own vertical extent above the walls.

## t2 CUT RATIONALE

Cuts of 6.30–8.60 all produce the SAME t2 (no geometry between 6.25 and
9.42 m). A higher cut with roof squash at 0.62 gives ratio 0.82 — Finding
TWELVE showed that 0.82 reads as "the same house" on the side-by-side sheet.
Cut at 4.50 gives ratio 0.711. Dropping squash to 0.42 would change the roof
pitch from 40° to 30°, changing the building's kind, not its condition.

## PIVOT CONTRACT

All tiers share one origin: footprint centre, ground plane, street side +Z.
Tier swap changes mesh only.

## CONTENT WIRING THE GAME BUILD MUST DO

- `town_buildings.tier_levels` bands: t1 = town 1-4, t2 = 5-8, t3 = 9-12.
- 61 ordinary houses across 8 districts. Shape c: 11 of 61.
- District colour applied by `town.gd _dress()` using KIT_MAT_NAMES.
