# The ordinary town house, shape "a" - tier ladder t1/t2/t3

Art lane, 29 Nov 2026, 01:34-02:xx CST. Generator: `tools/art/housegen.py`
(reproducible: `blender -b -noaudio -P tools/art/housegen.py -- --repo <repo>`).
Report and renders: `renders/art/town/house_a/`.

## Why this building and not another landmark

Measured off `origin/main`, not remembered:

* `assets/buildings/` holds **eleven** tier ladders (barracks, chapel, granary,
  hall, inn, market t1-t4, sawmill, watermill, well, windmill, workshop).
* `data/town/bellmire.json` holds **66 buildings**, of which **five** are
  landmarks and **61 are ordinary houses** - shape `a` 22, `b` 15, `c` 11,
  `d` 13.
* Content's `town_buildings.landmarks` names exactly the ten laddered buildings.

**So every named landmark already had a ladder and 92% of the town - the 61
houses the viewer actually sees as "the town" - had none.** There was no
`housegen.py`, no `town_house_*` mesh, and zero rows in the 49,873-line
WORK_PLAN mentioning a house ladder. Shape `a` is the most common of the four.

## Content wrote this ladder, and not where the other ladders read it from

Every previous building took its words from `town_buildings.landmarks.<key>`.
There is no `house` key there. The words for ordinary houses are in
**`town_buildings.districts.<id>.tiers[].see`** - eight districts x three tiers.
The thread is identical in all eight and content's own `_note` states the rule:
*"Condition tracks level: tier 1 is patched, tier 3 is prosperous."*

| tier | content's words, across all eight districts | band |
|---|---|---|
| t1 | "Low huts", "Low thatch houses in a crooked row", "patched", "lean-tos" | town level 1-4 |
| t2 | "Timber houses with tiled roofs", shutters, "smoke from every chimney" | 5-8 |
| t3 | "Stone-footed houses", "glazed windows", "whitewashed", tall | 9-12 |

Bands are `town_buildings.tier_levels` = `{1:1, 2:5, 3:9}`.

## t3 is the base model, because the base model already *is* content's t3

Measured off the evaluated depsgraph, `mk_house_a.glb`:

| material | z band | polys | reads as |
|---|---|---|---|
| MI_RockTrim | -0.007 .. 3.009 | 14454 | a stone ground floor |
| MI_UnevenBrick | 0.000 .. 3.000 | 337 | |
| MI_MetalOrnaments | 0.327 .. 2.038 | 5564 | ironwork |
| MI_WindowGlass | 1.088 .. 5.742 | 856 | already glazed |
| MI_WoodTrim | 2.877 .. 10.630 | 4418 | timber upper storeys |
| MI_WoodTrim_Wear | 0.028 .. 5.865 | 4280 | |
| MI_RoundTiles | 5.608 .. 11.136 | 2780 | a tiled roof |
| MI_Plaster | 0.000 .. 10.623 | 637 | |

Footprint 8.2498 x 9.6827, height 11.136, 63 nodes, 33,368 tris.
"Stone-footed", "glazed", "tiled", tall - that is content's t3 sentence. Under
Mr. E's *do not make what already exists*, **t3 is the base model re-pivoted and
re-exported, with no new geometry.** The ladder is built downward by reduction;
t1 is the only tier authored from nothing, because the kit has no hut.

## Wear here cannot be a finish - it must be geometry

`town.gd:960 _dress()` replaces every surface's material **by name** with the
project's shared `.tres`. Any albedo or tint authored here is discarded at load.
Two binding consequences:

1. the ladder must be a **shape change**, which is what content's words describe;
2. every emitted material name must be one of town.gd's 13 `KIT_MAT_NAMES`, or
   that surface ships untextured. Gated (`mat_names`).

## The engine-owned part: the roof tiles are the district signal

`town.gd:949-956` builds one tinted roof material per livery from
`MI_RoundTiles`; `_dress():970` swaps it in. town.gd's own header: *"Roof livery
is the district signal, coloured by adjacency."*

**Content's t1 is thatch, not tiles.** A t1 authored honestly to "low thatch
houses" would have blanked the district colour across all 61 houses for town
levels 1-4, and no gate on the mesh would have noticed - the mesh would be
right, the tint would simply have nothing to land on.

**Answer, art-side, no `.gd` change: every tier carries `MI_RoundTiles` on its
top surface.** t2 and t3 have a real tiled roof; t1 carries a **salvaged tile
ridge cap and a tile apron over the door** - which is what "patched" means.
Gated (`livery_surface`): tile area >= 2.0 m2 measured as **top-down projected
area**, and reaching within 0.35 m of the tier top excluding chimneys.

## What town.gd builds that no tier authors

The **livery tint itself**, the road, the plot rect and nav carve, the garden and
fence dressing, and every villager prop. This ladder ships geometry and material
*names* only. It does **not** author a district colour.

Also: the kit **already ships** `WindowShutters_*` objects on `mk_house_a`, and
they sit below the t2 cut, so t2 inherits content's shutters for free. None are
authored here - authoring a pair would have doubled them.

## The shipped numbers

| tier | height | footprint | tris | tile area (top-down) | door marker |
|---|---|---|---|---|---|
| t1 | 4.360 | 6.84 x 8.15 | 244 | 15.7 m2 | `Door_2_Round` |
| t2 | 7.174 | 8.2498 x 9.6827 | 27630 | 98.6 m2 | `Door_2_Round.001` |
| t3 | 11.143 | 8.2498 x 9.6827 | 33368 | 98.6 m2 | `Door_2_Round.001` |

Shared pivot: footprint centre on x/y, base at z = 0. No tier exceeds the base
footprint (`_rect()` sizes the plot from the base AABB; a deeper tier would put
its front wall in the carriageway). Verdict GREEN, 0 blanks, 0 frame clips,
errors [], and the empty-frame red-proof fires.

## WIRING - THE GAME BUILD LANE'S, NOT MINE

`scripts/town.gd`, the same shape as `HALL_TIER_MESHES` / `MARKET_TIER_MESHES`:

* add `const HOUSE_A_TIER_MESHES := false` (flip after an in-Godot render),
* when on, for every plot with `shape == "a"`, instance
  `res://assets/buildings/town_house_a_t{1,2,3}.glb` chosen from
  `town_tiers.tier_of()` on the town level, as a CHILD of the house node at its
  own origin, instead of `HOUSES.a.path`;
* keep `_dress(node, livery)` on whichever tier is instanced - **the tier meshes
  rely on it**, and it is what puts the district colour on the tile ridge at t1;
* `HOUSES.a.depth` (11.1) is unchanged and still correct: no tier is deeper than
  the base.

Shapes `b`, `c` and `d` have no ladder yet; they keep `HOUSES.<k>.path`
unchanged until the art lane ships them.
