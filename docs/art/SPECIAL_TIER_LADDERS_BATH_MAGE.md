# BATHHOUSE + MAGE TOWER TIER LADDERS (art lane, 30 Nov 2026, ~04:15 CST)

Generator: `tools/art/specialtiergen.py --bld bathhouse|mage_tower` (Z-up modular grid, template guildtiergen.py v2).
Meshes: `assets/buildings/town_bathhouse_t1/t2/t3.glb`, `town_mage_tower_t1/t2/t3.glb`.
Renders: `renders/art/town/bathhouse_tiers/`, `renders/art/town/mage_tower_tiers/` (front/side/back/hero x3 + side-by-side each).

| building | t1 make-do | t2 sound | t3 proud |
|---|---|---|---|
| bathhouse (6x8 body, one storey) | plaster, plain plank roof, shut window, crates | brick, tiled roof, thin windows, chimney | brick, wide windows, two chimneys, iron fence + posts |
| mage_tower (6x6 body) | 2 storeys, plaster, plank roof, one shutter | 3 storeys brick/plaster, conical tower roof | 3 storeys brick, balcony, iron fence, tower roof |

Measured (m, body+roof): bathhouse t1 6.26x9.56x6.31, t2/t3 8.25x9.68x8.02 (plot 8.02x9.42).
mage_tower t1 6.26x7.56x9.43, t2 6.75x6.75x16.17, t3 9.95x8.45x16.17 (fence widens it; plot 9.06x11.04).
Door markers `Door_Bathhouse_T1..3`, `Door_MageTower_T1..3` at glTF +Z 3.2-4.2, x=0. Front = +Z.

Checks: every render asserted non-blank, border==0, >6% of frame. Looked at both side-by-sides: upright, front toward camera.
Rough edges: t1 plank roofs have open gables; mage t2 is 16 m tall (kit tower roof ~7 m) vs t1 9.4 m - big jump, tallest in town;
FBX textures not on disk, flat tint by KIT name (town.gd _dress swaps by name).
WIRING (game build): wire town_bathhouse_t{1,2,3}.glb / town_mage_tower_t{1,2,3}.glb like guild/stables; old single-tier
town_bathhouse.glb / town_mage_tower.glb were built on the Y-up assumption and are superseded.
