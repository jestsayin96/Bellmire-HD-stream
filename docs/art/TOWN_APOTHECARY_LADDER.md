# Town Apothecary - Tier Ladder (v1)

**Filed:** 5 Dec 2026, ~06:50 CT. Art lane, branch `art`.
**Generator:** `tools/art/apothecarygen.py` (blender -b -P ... -- --repo <repo> --px 1024)
**Meshes:** `assets/buildings/town_apothecary_t1.glb` (90 KB), `_t2.glb` (116 KB), `_t3.glb` (149 KB)
**Renders:** `renders/art/town/apothecary/` - per tier front/side/back/hero (Knight beside it), plus `town_apothecary_tiers_side_by_side.png` and `_three_quarter.png`.

## Why this item
Every landmark family has a t1/t2/t3 ladder. The SHOPS (apothecary, armourer, general store, farrier) do not: town.gd builds them from loose props in `_yard`/shop code. Content already wrote the three tiers for the apothecary (`town_buildings.shops.apothecary`): The Herb Stall / The Apothecary / The Still-House. This is the first shop ladder.

## The ladder (wear tracks tier)
| Tier | Name | Size (m) | What it is |
|---|---|---|---|
| t1 | The Herb Stall | 3.9 x 3.0 x 2.4 | open lean-to, grey posts, patched canvas, plank counter, herbs on a string, sacks. Make-do. |
| t2 | The Apothecary | 5.0 x 4.9 x 4.6 | plaster and timber shop on a stone plinth, terracotta roof, brick chimney, green door, counter hatch, hanging sign, jar shelf, window box. |
| t3 | The Still-House | 8.5 x 5.9 x 6.6 | flint ground floor, timbered loft, slate roof, big brick stack, iron-bound door, glazed windows with bottles, lettered sign, lantern, lean-to with a copper still. |

## Fit proof
Scaled in metres, ground at z=0 (asserted), front = glTF +Z (door and sign face the camera in the "front" renders). Each tier rendered from front, side and back with the Knight body beside it for scale, and all three tiers side by side on one ground. Looked at: t1 hero, t3 hero, three-quarter sheet.

## What I saw (honest)
- The progression reads without counting: stall, then house, then two-storey works with an annex. Material and roof change at each step.
- WEAK: colour is washed (same kit palette and light as the vendor carts), so wear is carried by form and roof more than by colour. A texture pass would help t1/t3.
- WEAK: t3 front, the herb string and sign bracket crowd the loft windows.
- t1 canvas patches are only a couple of tones; it reads "open stall", less "patched".

## Checks
All 14 PNGs: opaque pixels > 100 and > 3% (shown by the script), border opaque pixels = 0 on every one (asserted; one early side-by-side failed the border check and was reframed).

## Wiring (game build, not my lane)
Nothing is wired. town.gd would load `res://assets/buildings/town_apothecary_t<k>.glb` in place of the apothecary shop props at the shop's tier (1/2/3), as with the stables ladder. Shop slot origin is the building centre on the ground, front +Z.

## Not done
Armourer, general store, farrier ladders follow the same recipe - next items.
