# BATHHOUSE AND MAGE TOWER TIER LADDERS (art lane, 4 Dec 2026, ~13:50 CT)

Generator: `tools/art/specialtiergen.py` (Z-up modular grid; `--bld bathhouse|mage_tower`). Files: `assets/buildings/town_bathhouse_t1..t3.glb`, `town_mage_tower_t1..t3.glb`.
Renders: `renders/art/town/bathhouse_tiers/` and `renders/art/town/mage_tower_tiers/` (13 PNGs each: front/side/back/hero x3 + side-by-side).

| bldg | t1 make-do | t2 sound | t3 proud |
|---|---|---|---|
| bathhouse | one storey, plain wood-plank roof, crates at the door | stone ground floor, tiled steep roof, glazed windows | iron-gated bays, two chimneys with steam |
| mage tower | plaster and wood, plank roof, shut up | stone base, tiles, spire, purple banners | stone both faces, iron fence, balcony, lit crystal with orbit rings |

Measured (m, body+roof): bathhouse t1 7.13x9.56x6.31, t2 8.25x9.68x8.02, t3 8.29x9.68x11.18 (plot 8.02x9.42).
Mage tower t1 6.68x8.40x9.43, t2 8.02x8.73x16.57, t3 9.95x9.12x18.27 (plot 9.06x11.04).
Front = glTF +Z, pivot footprint centre, ground z=0.

## Gates
Blank, border (0) and too-small checks pass on all 26 renders (side-by-sides 7.9% and 9.0% opaque). I LOOKED at both side-by-sides: upright, front toward camera, wear reads t1 patched to t3 cut stone.

## Rough edges
- Subjects are small in the side-by-side frame (~8-9% opaque); tighten the camera if the hub wants a bigger sheet.
- t2/t3 footprints exceed the plot by ~0.2-0.9 m (kit overhang, fence).
- Flat KIT-name tints; names kept for town.gd _dress().
